const {
  onDocumentCreated,
} = require("firebase-functions/v2/firestore");

const {
  initializeApp,
} = require("firebase-admin/app");

const {
  getFirestore,
} = require("firebase-admin/firestore");

const {
  getMessaging,
} = require("firebase-admin/messaging");

initializeApp();

const db = getFirestore();


// ======================================================
// 1. CHAT MESSAGE → CREATE NOTIFICATION DOCUMENT
// ======================================================

exports.createChatNotification = onDocumentCreated(
    "chats/{chatId}/messages/{messageId}",
    async (event) => {
      const snapshot = event.data;

      if (!snapshot) {
        return;
      }

      const message = snapshot.data();

      const senderId = message.senderId;
      const receiverId = message.receiverId;

      if (!senderId || !receiverId) {
        console.log("Missing senderId or receiverId");
        return;
      }

      // Get sender information
      const senderDoc = await db
          .collection("users")
          .doc(senderId)
          .get();

      const senderData = senderDoc.data() || {};

      let senderName =
          senderData.userName || "APUMart User";


      // if sender is seller -> use shop name
      const roles = senderData.roles;

      if (
        roles &&
        Array.isArray(roles) &&
        roles.includes("seller")
      ) {
        const sellerDoc = await db
            .collection("sellers")
            .doc(senderId)
            .get();

        if (sellerDoc.exists) {
          const sellerData =
              sellerDoc.data() || {};

          if (sellerData.shopName) {
            senderName =
                sellerData.shopName;
          }
        }
      }


      let body = "";

      switch (message.type) {
        case "image":
          body = "📷 Photo";
          break;

        case "text":
        default:
          body = message.message || "";
          break;
      }

      const notificationRef = db
          .collection("notification")
          .doc(receiverId)
          .collection("items")
          .doc();

      await notificationRef.set({
        title: senderName,
        message: body,

        type: "chat",

        senderId: senderId,
        receiverId: receiverId,

        chatId: event.params.chatId,
        messageId: event.params.messageId,

        isRead: false,

        createdAt: new Date(),
      });

      console.log(
          `Chat notification created for ${receiverId}`,
      );

      return null;
    },
);


exports.sendNotificationToAndroid = onDocumentCreated(
    "notification/{userId}/items/{notificationId}",
    async (event) => {
      const snapshot = event.data;

      if (!snapshot) {
        return;
      }

      const notification = snapshot.data();

      const userId = event.params.userId;

      const title =
          notification.title || "APUMart";

      const body =
          notification.message || "";

      const type =
          notification.type || "";

      const tokensSnapshot = await db
          .collection("users")
          .doc(userId)
          .collection("devices")
          .where("platform", "==", "android")
          .where("enabled", "==", true)
          .get();

      if (tokensSnapshot.empty) {
        console.log("No Android devices found.");
        return;
      }

      const tokens = [];

      tokensSnapshot.forEach((doc) => {
        const data = doc.data();

        if (data.fcmToken) {
          tokens.push(data.fcmToken);
        }
      });

      if (tokens.length === 0) {
        console.log("No FCM tokens.");
        return;
      }

      const message = {
        notification: {
          title: title,
          body: body,
        },

        data: {
          type: String(type),

          notificationId:
              event.params.notificationId,

          chatId:
              String(notification.chatId || ""),

          senderId:
              String(notification.senderId || ""),
        },

        android: {
          priority: "high",

          notification: {
            channelId: "apumart_default",
            sound: "default",
          },
        },

        tokens: tokens,
      };

      const response =
          await getMessaging()
              .sendEachForMulticast(message);

      console.log(
          "Successfully sent:",
          response.successCount,
      );

      console.log(
          "Failed:",
          response.failureCount,
      );

      return null;
    },
);
