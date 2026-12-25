"""把「小窗口」里的 18 张缩略图匹配到视频文件（直方图 + 像素结构双指标）。"""
import os, json, cv2, numpy as np

THUMB_DIR = r'C:\Users\makai\Desktop\需求\小窗口'
VID_DIR = r'C:\Users\makai\Desktop\新建文件夹\Payload\naiwa.app'


def imread_u(path):
    buf = np.fromfile(path, dtype=np.uint8)
    return cv2.imdecode(buf, cv2.IMREAD_COLOR)


def feat(img):
    img = cv2.resize(img, (64, 80), interpolation=cv2.INTER_AREA)
    gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    hist_g = cv2.calcHist([gray], [0], None, [32], [0, 256])
    cv2.normalize(hist_g, hist_g)
    hsv = cv2.cvtColor(img, cv2.COLOR_BGR2HSV)
    hist_h = cv2.calcHist([hsv], [0, 1], None, [18, 16], [0, 180, 0, 256])
    cv2.normalize(hist_h, hist_h)
    g = gray.astype(np.float32).ravel()
    g = (g - g.mean()) / (g.std() + 1e-6)
    return hist_g, hist_h, g


def score(a, b):
    s1 = cv2.compareHist(a[0], b[0], cv2.HISTCMP_CORREL)
    s2 = cv2.compareHist(a[1], b[1], cv2.HISTCMP_CORREL)
    s3 = float(np.dot(a[2], b[2]) / a[2].size)
    return 0.4 * max(s1, 0) + 0.3 * max(s2, 0) + 0.3 * max(s3, 0)


# 1) 预取每个视频的多帧特征
vfeat = {}
for v in sorted(f for f in os.listdir(VID_DIR) if f.endswith('.mp4')):
    cap = cv2.VideoCapture(os.path.join(VID_DIR, v))
    fps = cap.get(cv2.CAP_PROP_FPS) or 30.0
    n = cap.get(cv2.CAP_PROP_FRAME_COUNT) or 0
    dur = n / fps if fps else 0
    frames = []
    for t in np.linspace(0, max(dur - 0.05, 0), 12):
        cap.set(cv2.CAP_PROP_POS_MSEC, float(t) * 1000)
        ok, frame = cap.read()
        if ok:
            frames.append(feat(frame))
    cap.release()
    if frames:
        vfeat[v] = frames

# 2) 缩略图匹配
rows = []
for name in sorted(os.listdir(THUMB_DIR)):
    if not name.lower().endswith('.png'):
        continue
    img = imread_u(os.path.join(THUMB_DIR, name))
    img = img[: int(img.shape[0] * 0.86)]           # 裁掉底部名条
    tf = feat(img)
    ranked = sorted(((max(score(tf, f) for f in fs), v) for v, fs in vfeat.items()), reverse=True)
    rows.append({'thumb': name, 'top1': ranked[0][1], 's1': round(ranked[0][0], 3),
                 'top2': ranked[1][1], 's2': round(ranked[1][0], 3)})

print(json.dumps(rows, ensure_ascii=False, indent=1))
