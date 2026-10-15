// ignore_for_file: deprecated_member_use

import 'dart:ui';
import 'package:bot_toast/bot_toast.dart';
// ignore: unnecessary_import
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class Toast {
  Toast._();

  static CancelFunc showSuccess(String message, BuildContext context, Icon icon){
     final theme = Theme.of(context);
      return BotToast.showCustomText(
        onlyOne: true,
        clickClose: false,
        duration: Duration(seconds: 3),
        crossPage: true,
        align: Alignment(0.0, 0.90),
        toastBuilder: (cancelFunc) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16,vertical: 12),
              child: ClipRRect(
                clipBehavior: Clip.antiAlias,
                borderRadius: BorderRadius.circular(25),
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: 10,
                    sigmaY: 10,
                  ),
                  child: Container(
                    constraints: BoxConstraints(
                      maxWidth: 500,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      // Important: use transparency
                      color: Colors.lightGreen.withOpacity(0.35),
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(
                        color: theme.colorScheme.inversePrimary.withOpacity(0.2),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconTheme(data: IconThemeData(size: 25, color: Colors.green), 
                        child: icon),
                        const SizedBox(width: 10,),
                        Flexible( 
                          child: Text(
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            message,
                            style: TextStyle(
                            color: theme.colorScheme.secondary,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
  }

  static void showInfo(){}

  static CancelFunc showWarning(String message, BuildContext context, Icon icon){
    final theme = Theme.of(context);
      return BotToast.showCustomText(
        onlyOne: true,
        clickClose: false,
        duration: Duration(seconds: 5),
        crossPage: true,
        align: Alignment(0.0, 0.90),
        toastBuilder: (cancelFunc) {
          return SafeArea(
            child: Padding(
               padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
              child: ClipRRect(
                clipBehavior: Clip.antiAlias,
                borderRadius: BorderRadius.circular(25),
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: 20,
                    sigmaY: 20,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      // Important: use transparency
                      color: const Color.fromARGB(255, 255, 255, 0).withOpacity(0.38),
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(
                        color: theme.colorScheme.inversePrimary.withOpacity(0.2),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconTheme(data: IconThemeData(size: 25, color: theme.colorScheme.tertiary), 
                        child: icon),
                        SizedBox(width: 5,),
                        Flexible(
                          child: Text(
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            message,
                            style: TextStyle(
                            color: theme.colorScheme.secondary,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
  }

  static CancelFunc showError(String message, BuildContext context, Icon icon){
     final theme = Theme.of(context);
      return BotToast.showCustomText(
        onlyOne: true,
        clickClose: false,
        duration: Duration(seconds: 5),
        crossPage: true,
        align: Alignment(0.0, 0.90),
        toastBuilder: (cancelFunc) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
              child: ClipRRect(
                clipBehavior: Clip.antiAlias,
                borderRadius: BorderRadius.circular(25),
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: 10,
                    sigmaY: 10,
                  ),
                  child: Container(
                    constraints: BoxConstraints(
                      maxWidth: 500,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      // Important: use transparency
                      color: Colors.redAccent.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(
                        color: theme.colorScheme.inversePrimary.withOpacity(0.2),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconTheme(data: IconThemeData(size: 25, color: Colors.red), 
                        child: icon),
                        SizedBox(width: 5,),
                          Flexible(
                            child: Text(
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              message,
                              style: TextStyle(
                              color: theme.colorScheme.secondary,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ), 
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
  }

  static CancelFunc showToast(String message, BuildContext context) {
      final theme = Theme.of(context);
      return BotToast.showCustomText(
        onlyOne: true,
        clickClose: true,
        duration: Duration(seconds: 5),
        crossPage: true,
        align: Alignment(0.0, 0.90),
        toastBuilder: (cancelFunc) {
          return ClipRRect(
            clipBehavior: Clip.antiAlias,
            borderRadius: BorderRadius.circular(25),
            child: BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: 16,
                sigmaY: 10,
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  // Important: use transparency
                  color: Colors.grey.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(
                    color: theme.colorScheme.inversePrimary.withOpacity(0.2),
                    width: 1,
                  ),
                ),
                child: Text(
                  message,
                  style: TextStyle(
                    color: theme.colorScheme.inversePrimary,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          );
        },
      );
    }



    static CancelFunc showLoadingToast(BuildContext context) {
      final theme = Theme.of(context);
      return BotToast.showCustomLoading(
        backgroundColor: Colors.transparent,
        clickClose: true,
        duration: Duration(seconds: 5),
        crossPage: true,
        align: Alignment.center,
        toastBuilder: (cancelFunc) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
              child: ClipRRect(
                clipBehavior: Clip.antiAlias,
                borderRadius: BorderRadius.circular(20),
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: 10,
                    sigmaY: 10,
                  ),
                  child: Container( 
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      // Important: use transparency
                      color: Colors.grey.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: theme.colorScheme.inversePrimary.withOpacity(0.2),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 25,
                          height: 25,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: theme.colorScheme.inversePrimary,
                          ),
                        ),

                        SizedBox(width: 10,),

                          Text(
                             "loading...",
                              style: TextStyle(
                              color: theme.colorScheme.inversePrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ), 
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
  }

 static CancelFunc showNotification(
    String message,
    BuildContext context,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return BotToast.showCustomNotification(
      onlyOne: true,
      duration: const Duration(seconds: 5),
      crossPage: true,
      align: Alignment.topCenter,

      toastBuilder: (cancelFunc) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ), 
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: 18,
                    sigmaY: 18,
                  ),
                  child: Container(
                    constraints: const BoxConstraints(
                      minHeight: 58,
                      maxWidth: 500,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.surface.withOpacity(0.82),
                      borderRadius: BorderRadius.circular(18),
              
                      border: Border.all(
                        color: colorScheme.outline.withOpacity(0.18),
                        width: 1,
                      ),
              
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.15),
                          blurRadius: 20,
                          spreadRadius: 1,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
              
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Notification icon
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: colorScheme.primary.withOpacity(0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.notifications_rounded,
                            size: 25,
                            color: colorScheme.primary,
                          ),
                        ),
              
                        const SizedBox(width: 12),
              
                        // Message
                           Flexible(
                          child: Text(
                            message,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurface,
                              fontWeight: FontWeight.w500,
                              height: 1.3,
                            ),
                          ),
                        ),
                          

            
              
                        const SizedBox(width: 8),
              
                        // Close button
                        IconButton(
                          onPressed: cancelFunc,
                          icon: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 32,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ),
        );
      },
    );
  }
 
//  static CancelFunc showNotification(
//     String message,
//     String message2,
//     BuildContext context,
//     VoidCallback? onTap,
//   ) {
//     final theme = Theme.of(context);
//     final colorScheme = theme.colorScheme;

//     return BotToast.showCustomNotification(
//       onlyOne: true,
//       duration: const Duration(seconds: 5),
//       crossPage: true,
//       align: Alignment.topCenter,

//       toastBuilder: (cancelFunc) {
//         return SafeArea(
//           child: Padding(
//             padding: const EdgeInsets.symmetric(
//               horizontal: 16,
//               vertical: 12,
//             ),
//             child: GestureDetector(
//               onTap: () {

//                 cancelFunc();

//                 if(onTap != null){
//                   onTap();
//                 }
//               },
//               child: ClipRRect(
//                 borderRadius: BorderRadius.circular(18),
//                 child: BackdropFilter(
//                   filter: ImageFilter.blur(
//                     sigmaX: 18,
//                     sigmaY: 18,
//                   ),
//                   child: Container(
//                     constraints: const BoxConstraints(
//                       minHeight: 58,
//                       maxWidth: 500,
//                     ),
//                     padding: const EdgeInsets.symmetric(
//                       horizontal: 14,
//                       vertical: 10,
//                     ),
//                     decoration: BoxDecoration(
//                       color: colorScheme.surface.withOpacity(0.82),
//                       borderRadius: BorderRadius.circular(18),
              
//                       border: Border.all(
//                         color: colorScheme.outline.withOpacity(0.18),
//                         width: 1,
//                       ),
              
//                       boxShadow: [
//                         BoxShadow(
//                           color: Colors.black.withOpacity(0.15),
//                           blurRadius: 20,
//                           spreadRadius: 1,
//                           offset: const Offset(0, 6),
//                         ),
//                       ],
//                     ),
              
//                     child: Row(
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         // Notification icon
//                         Container(
//                           width: 36,
//                           height: 36,
//                           decoration: BoxDecoration(
//                             color: colorScheme.primary.withOpacity(0.12),
//                             shape: BoxShape.circle,
//                           ),
//                           child: Icon(
//                             Icons.notifications_rounded,
//                             size: 25,
//                             color: colorScheme.primary,
//                           ),
//                         ),
              
//                         const SizedBox(width: 12),
              
//                         // Message
//                        Column(
//                         mainAxisSize: MainAxisSize.min,
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                            Flexible(
//                           child: Text(
//                             message,
//                             maxLines: 3,
//                             overflow: TextOverflow.ellipsis,
//                             style: theme.textTheme.bodyMedium?.copyWith(
//                               color: colorScheme.onSurface,
//                               fontWeight: FontWeight.w500,
//                               height: 1.3,
//                             ),
//                           ),
//                         ),
//                            Flexible(
//                           child: Text(
//                             message2,
//                             maxLines: 3,
//                             overflow: TextOverflow.ellipsis,
//                             style: theme.textTheme.bodyMedium?.copyWith(
//                               color: colorScheme.onSurface,
//                               fontWeight: FontWeight.w500,
//                               height: 1.3,
//                             ),
//                           ),
//                         ),
//                         ],
//                        ),
              
//                         const SizedBox(width: 8),
              
//                         // Close button
//                         IconButton(
//                           onPressed: cancelFunc,
//                           icon: Icon(
//                             Icons.close_rounded,
//                             size: 18,
//                             color: colorScheme.onSurfaceVariant,
//                           ),
//                           visualDensity: VisualDensity.compact,
//                           padding: EdgeInsets.zero,
//                           constraints: const BoxConstraints(
//                             minWidth: 32,
//                             minHeight: 32,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//           ),
//         );
//       },
//     );
//   }

}