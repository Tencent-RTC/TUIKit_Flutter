// Copyright (c) 2024 Tencent. All rights reserved.
// Author: eddardliu

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

typedef void (^VideoRecorderRecordResultCallback)(NSString *_Nullable videoPath, UIImage *_Nullable image, int32_t duration);

@class VideoRecorderController;

@protocol VideoRecorderImageEditing <NSObject>
- (UIView *)videoRecorder:(VideoRecorderController *)controller
         editViewForImage:(UIImage *)image
                confirmed:(void (^)(UIImage *editedImage))confirmed
                cancelled:(void (^)(void))cancelled;
@end

@interface VideoRecorderController : UIViewController
@property(nullable, nonatomic, strong) NSString* recordFilePath;
@property(nullable, nonatomic) VideoRecorderRecordResultCallback resultCallback;
@property(nonatomic, strong, nullable) id<VideoRecorderImageEditing> imageEditor;
- (instancetype)init;
@end

NS_ASSUME_NONNULL_END
