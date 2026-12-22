package com.tencent.cloud.tuikit.flutter.tuichatkit.videorecorder.view.preview;
import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Matrix;
import android.graphics.Rect;
import android.media.ExifInterface;
import android.os.Build;
import android.os.Bundle;
import android.util.Log;
import android.util.TypedValue;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.view.ViewTreeObserver;
import android.widget.FrameLayout;
import androidx.activity.OnBackPressedCallback;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;
import androidx.fragment.app.Fragment;
import com.tencent.cloud.tuikit.flutter.tuichatkit.videorecorder.config.VideoRecorderConstants;
import com.tencent.cloud.tuikit.flutter.tuichatkit.videorecorder.view.VideoRecorderActivity;
import io.trtc.tuikit.albumpickercore.api.ImageEditListener;
import io.trtc.tuikit.albumpickercore.api.ImageEditView;
import java.io.File;
import java.io.FileOutputStream;

public class PicturePreviewFragment extends Fragment {

    private final String TAG = PicturePreviewFragment.class.getSimpleName() + "_" + hashCode();
    private static final int EDITED_IMAGE_QUALITY = 90;
    private static final int IME_FALLBACK_MIN_HEIGHT_DP = 100;
    private static final int IME_FALLBACK_NAV_BAR_BUFFER_DP = 48;

    private final Context mContext;

    private String mPictureFilePath;
    private ImageEditView mImageEditView;
    private FrameLayout mRootContainer;
    private View mDecorView;
    private ViewTreeObserver.OnGlobalLayoutListener mImeFallbackLayoutListener;
    private int mLastRealImeBottom = 0;
    private int mLastNavBottom = 0;
    private int mFallbackImeBottom = 0;

    public PicturePreviewFragment(Context context) {
        mContext = context;
    }

    @Override
    public void onCreate(@Nullable Bundle savedInstanceState) {
        Log.i(TAG, "onCreate");
        super.onCreate(savedInstanceState);
    }

    @Override
    public View onCreateView(LayoutInflater inflater, ViewGroup container, Bundle savedInstanceState) {
        Log.i(TAG, "onCreateView");
        initExternalParameters();

        Log.i(TAG, "preview picture. file path = " + mPictureFilePath);
        Bitmap sourceBitmap = decodeBitmapWithExif(mPictureFilePath);
        if (sourceBitmap == null) {
            Log.e(TAG, "decode bitmap fail");
            FrameLayout placeholder = new FrameLayout(mContext);
            placeholder.post(this::onEditCancel);
            return placeholder;
        }

        Activity activity = getActivity();
        if (activity instanceof VideoRecorderActivity) {
            ((VideoRecorderActivity) activity).applyPicturePreviewSystemBars();
        }

        mImageEditView = new ImageEditView(mContext, sourceBitmap, new ImageEditListener() {
            @Override
            public void onEditCompleted(@NonNull Bitmap editedBitmap) {
                onEditConfirmed(editedBitmap);
            }

            @Override
            public void onEditCancelled() {
                onEditCancel();
            }
        });
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            mRootContainer = new FrameLayout(mContext);
            mRootContainer.addView(mImageEditView, new FrameLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT,
                    ViewGroup.LayoutParams.MATCH_PARENT));
            installLegacyImeInsetsFallback(mRootContainer);
            return mRootContainer;
        }
        return mImageEditView;
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle savedInstanceState) {
        super.onViewCreated(view, savedInstanceState);
        registerBackPressedHandler();
    }

    @Override
    public void onDestroyView() {
        Log.i(TAG, "onDestroyView");
        removeLegacyImeInsetsFallback();
        Activity activity = getActivity();
        if (activity instanceof VideoRecorderActivity) {
            ((VideoRecorderActivity) activity).restoreRecorderSystemBars();
        }
        super.onDestroyView();
    }

    @SuppressWarnings("deprecation")
    private void installLegacyImeInsetsFallback(@NonNull FrameLayout container) {
        final int minKeyboardHeightPx = dpToPx(IME_FALLBACK_MIN_HEIGHT_DP);
        final int navBarBufferPx = dpToPx(IME_FALLBACK_NAV_BAR_BUFFER_DP);
        final Rect visibleFrame = new Rect();
        final int[] containerLocation = new int[2];

        ViewCompat.setOnApplyWindowInsetsListener(container, (v, insets) -> {
            int realImeBottom = insets.getInsets(WindowInsetsCompat.Type.ime()).bottom;
            mLastRealImeBottom = realImeBottom;
            mLastNavBottom = insets.getInsets(WindowInsetsCompat.Type.navigationBars()).bottom;
            if (realImeBottom > 0) {
                mFallbackImeBottom = 0;
                return insets;
            }
            if (mFallbackImeBottom <= 0) {
                return insets;
            }
            Insets sys = insets.getSystemWindowInsets();
            if (sys.bottom >= mFallbackImeBottom) {
                return insets;
            }
            return new WindowInsetsCompat.Builder(insets)
                    .setSystemWindowInsets(Insets.of(sys.left, sys.top, sys.right, mFallbackImeBottom))
                    .build();
        });

        Activity activity = getActivity();
        if (activity == null || activity.getWindow() == null) {
            return;
        }
        mDecorView = activity.getWindow().getDecorView();
        mImeFallbackLayoutListener = () -> {
            if (!container.isAttachedToWindow() || container.getHeight() <= 0) {
                return;
            }
            mDecorView.getWindowVisibleDisplayFrame(visibleFrame);
            if (visibleFrame.bottom <= 0) {
                return;
            }
            container.getLocationOnScreen(containerLocation);
            int containerBottom = containerLocation[1] + container.getHeight();
            int overlap = Math.max(0, containerBottom - visibleFrame.bottom);
            int threshold = Math.max(minKeyboardHeightPx, mLastNavBottom + navBarBufferPx);
            int detectedImeBottom = overlap >= threshold ? overlap : 0;
            if (mLastRealImeBottom > 0) {
                mFallbackImeBottom = 0;
                return;
            }
            if (detectedImeBottom != mFallbackImeBottom) {
                mFallbackImeBottom = detectedImeBottom;
                ViewCompat.requestApplyInsets(container);
            }
        };
        mDecorView.getViewTreeObserver().addOnGlobalLayoutListener(mImeFallbackLayoutListener);
    }

    private void removeLegacyImeInsetsFallback() {
        if (mDecorView != null && mImeFallbackLayoutListener != null) {
            ViewTreeObserver observer = mDecorView.getViewTreeObserver();
            if (observer.isAlive()) {
                observer.removeOnGlobalLayoutListener(mImeFallbackLayoutListener);
            }
        }
        mImeFallbackLayoutListener = null;
        mDecorView = null;
        if (mRootContainer != null) {
            ViewCompat.setOnApplyWindowInsetsListener(mRootContainer, null);
            mRootContainer = null;
        }
        mLastRealImeBottom = 0;
        mLastNavBottom = 0;
        mFallbackImeBottom = 0;
    }

    private int dpToPx(int dp) {
        return (int) TypedValue.applyDimension(
                TypedValue.COMPLEX_UNIT_DIP, dp, mContext.getResources().getDisplayMetrics());
    }

    @Override
    public void onDestroy() {
        Log.i(TAG, "onDestroy");
        super.onDestroy();
    }

    private void registerBackPressedHandler() {
        OnBackPressedCallback callback = new OnBackPressedCallback(true) {
            @Override
            public void handleOnBackPressed() {
                if (mImageEditView != null && mImageEditView.onBackPressed()) {
                    return;
                }
                setEnabled(false);
                requireActivity().getOnBackPressedDispatcher().onBackPressed();
            }
        };
        requireActivity().getOnBackPressedDispatcher().addCallback(getViewLifecycleOwner(), callback);
    }

    private void onEditConfirmed(Bitmap editedBitmap) {
        String editedPath = saveBitmapToFile(editedBitmap);
        if (editedPath == null) {
            Log.e(TAG, "save edited bitmap fail, fallback to origin path");
            editedPath = mPictureFilePath;
        }
        finishEdit(editedPath);
    }

    private void onEditCancel() {
        ((AppCompatActivity) mContext).getSupportFragmentManager().popBackStack();
    }

    private void finishEdit(String editedFilePath) {
        Log.i(TAG, "finish edit. path = " + editedFilePath);
        Intent resultIntent = new Intent();
        if (editedFilePath != null) {
            resultIntent.putExtra(VideoRecorderConstants.PARAM_NAME_EDITED_FILE_PATH, editedFilePath);
            resultIntent.putExtra(VideoRecorderConstants.PARAM_NAME_RECORD_TYPE, VideoRecorderConstants.RECORD_TYPE_PHOTO);
        }
        ((Activity) mContext).setResult(Activity.RESULT_OK, resultIntent);
        ((Activity) mContext).finish();
    }

    private Bitmap decodeBitmapWithExif(String filePath) {
        if (filePath == null || filePath.isEmpty()) {
            return null;
        }
        Bitmap bitmap = BitmapFactory.decodeFile(filePath);
        if (bitmap == null) {
            return null;
        }
        return applyExifOrientation(bitmap, readExifOrientation(filePath));
    }

    private int readExifOrientation(String filePath) {
        try {
            ExifInterface exif = new ExifInterface(filePath);
            return exif.getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL);
        } catch (Exception e) {
            Log.e(TAG, "read exif orientation fail, " + e);
            return ExifInterface.ORIENTATION_NORMAL;
        }
    }

    private Bitmap applyExifOrientation(Bitmap bitmap, int orientation) {
        Matrix matrix = new Matrix();
        switch (orientation) {
            case ExifInterface.ORIENTATION_ROTATE_90:
                matrix.postRotate(90);
                break;
            case ExifInterface.ORIENTATION_ROTATE_180:
                matrix.postRotate(180);
                break;
            case ExifInterface.ORIENTATION_ROTATE_270:
                matrix.postRotate(270);
                break;
            case ExifInterface.ORIENTATION_FLIP_HORIZONTAL:
                matrix.postScale(-1, 1);
                break;
            case ExifInterface.ORIENTATION_FLIP_VERTICAL:
                matrix.postScale(1, -1);
                break;
            case ExifInterface.ORIENTATION_TRANSPOSE:
                matrix.postRotate(90);
                matrix.postScale(-1, 1);
                break;
            case ExifInterface.ORIENTATION_TRANSVERSE:
                matrix.postRotate(270);
                matrix.postScale(-1, 1);
                break;
            default:
                return bitmap;
        }
        return createRotatedBitmap(bitmap, matrix);
    }

    private Bitmap createRotatedBitmap(Bitmap bitmap, Matrix matrix) {
        try {
            Bitmap rotated = Bitmap.createBitmap(
                    bitmap, 0, 0, bitmap.getWidth(), bitmap.getHeight(), matrix, true);
            if (rotated != bitmap) {
                bitmap.recycle();
            }
            return rotated;
        } catch (OutOfMemoryError e) {
            Log.e(TAG, "apply exif orientation oom, " + e);
            return bitmap;
        }
    }

    @Nullable
    private String saveBitmapToFile(Bitmap bitmap) {
        if (bitmap == null) {
            return null;
        }
        File outputFile = new File(mContext.getCacheDir(),
                "video_recorder_edited_" + System.currentTimeMillis() + ".jpg");
        FileOutputStream outputStream = null;
        try {
            outputStream = new FileOutputStream(outputFile);
            bitmap.compress(Bitmap.CompressFormat.JPEG, EDITED_IMAGE_QUALITY, outputStream);
        } catch (Throwable e) {
            Log.e(TAG, "save edited bitmap fail, " + e);
            return null;
        } finally {
            if (outputStream != null) {
                try {
                    outputStream.close();
                } catch (Exception e) {
                    Log.e(TAG, "close edited bitmap file fail, " + e);
                }
            }
        }
        return outputFile.getAbsolutePath();
    }

    private void initExternalParameters() {
        Bundle bundle = getArguments();
        if (bundle == null) {
            return;
        }
        mPictureFilePath = bundle.getString(VideoRecorderConstants.PARAM_NAME_EDIT_FILE_PATH);
    }
}
