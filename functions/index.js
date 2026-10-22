
const {
  onDocumentCreated,
} = require("firebase-functions/v2/firestore");

const {
  onCall,
  HttpsError,
} = require("firebase-functions/v2/https");

const {
  initializeApp,
} = require("firebase-admin/app");

const {
  getFirestore,
} = require("firebase-admin/firestore");

const {
  getAuth,
} = require("firebase-admin/auth");

const {
  getMessaging,
} = require("firebase-admin/messaging");

initializeApp();

const db = getFirestore();
const auth = getAuth();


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


// 2. notification → sendNotificationToAndroid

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

// 3. delete → user

exports.deleteUser = onCall(
  { region: "asia-southeast1" },
  async (request) => {

  console.log("deleteUser invoked");
  console.log("Authenticated UID:", request.auth?.uid ?? null);
  console.log("App project:", process.env.GCLOUD_PROJECT);

  if (!request.auth) {
    throw new HttpsError(
      "unauthenticated",
       "Callable request has no authenticated user.",
    );
  }

  const adminUid = request.auth.uid;
  const { uid } = request.data || {};

  if (typeof uid !== "string" || !uid.trim()) {
    throw new HttpsError(
      "invalid-argument",
      "A valid user UID is required.",
    );
  }

  if (uid === adminUid) {
    throw new HttpsError(
      "failed-precondition",
      "You cannot delete your own admin account.",
    );
  }

  // Verify the caller's admin role.
  const adminDoc = await db
      .collection("users")
      .doc(adminUid)
      .get();

  const roles = adminDoc.data()?.roles;

  if (!adminDoc.exists ||
      !Array.isArray(roles) ||
      !roles.includes("admin")) {
    throw new HttpsError(
      "permission-denied",
      "Only administrators can delete users.",
    );
  }

  const userRef = db.collection("users").doc(uid);
  const sellerRef = db.collection("sellers").doc(uid);

  try {
    // Delete products owned by this seller.
    const products = await db
        .collection("products")
        .where("sellerId", "==", uid)
        .get();

    for (let i = 0; i < products.docs.length; i += 400) {
      const batch = db.batch();

      for (const product of products.docs.slice(i, i + 400)) {
        batch.delete(product.ref);
      }

      await batch.commit();
    }

    // Delete seller applications.
    // Change "uid" to "userId" if that is your field name.
    const applications = await db
        .collection("sellerApplications")
        .where("uid", "==", uid)
        .get();

    for (let i = 0; i < applications.docs.length; i += 400) {
      const batch = db.batch();

      for (const application of applications.docs.slice(i, i + 400)) {
        batch.delete(application.ref);
      }

      await batch.commit();
    }

    // Delete seller and user documents, including subcollections.
    await db.recursiveDelete(sellerRef);
    await db.recursiveDelete(userRef);

    // Delete Firebase Authentication account.
    try {
      await auth.deleteUser(uid);
    } catch (error) {
      if (error.code !== "auth/user-not-found") {
        throw error;
      }
    }

    return {
      success: true,
      message: "User deleted successfully.",
    };
  } catch (error) {
    console.error("deleteUser error:", error);

    if (error instanceof HttpsError) {
      throw error;
    }

    throw new HttpsError(
      "internal",
      "Deletion failed or was incomplete. Check Cloud Function logs.",
    );
  }
});
