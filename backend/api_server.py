#!/usr/bin/env python3
"""FitMagic 預覽版後端：真實化底圖 AI 生成 API（port 8123）。

POST /api/generate-base
  body: {height, weight, chest, waist, hip, bodyType, skinTone, hairStyle}
  return: {"image": "data:image/jpeg;base64,..."}
"""
import base64
import io

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from PIL import Image

from generate_image import generate_image

app = FastAPI()
app.add_middleware(
    CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"]
)

SKIN_DESC = {
    0: "very fair porcelain",
    1: "light natural beige",
    2: "light wheat tan",
    3: "warm bronze tan",
    4: "deep brown",
}
HAIR_DESC = {
    0: "short neat dark bob haircut",
    1: "long straight dark hair",
    2: "dark hair tied up in a neat bun",
}
BODY_TYPE_EN = {
    "沙漏形": "hourglass",
    "梨形": "pear-shaped",
    "倒三角形": "inverted-triangle with broader shoulders",
    "長方形": "straight rectangle",
    "自然形": "balanced natural",
}


class GenReq(BaseModel):
    height: float = 168
    weight: float = 58
    chest: float = 86
    waist: float = 68
    hip: float = 92
    bodyType: str = ""
    skinTone: int = 1
    hairStyle: int = 0


@app.get("/api/health")
def health():
    return {"ok": True}


@app.post("/api/generate-base")
async def generate_base(req: GenReq):
    skin = SKIN_DESC.get(req.skinTone, SKIN_DESC[1])
    hair = HAIR_DESC.get(req.hairStyle, HAIR_DESC[0])
    body_en = BODY_TYPE_EN.get(req.bodyType, req.bodyType)
    shape = f", {body_en} body shape" if body_en else ""
    prompt = (
        "Full-body studio photograph of a young East Asian female fashion model, "
        "standing straight and facing the camera, arms relaxed slightly away from the body, "
        f"entire body visible from head to toe. {skin} skin tone, {hair}. "
        f"Body proportions: height {req.height:.0f} cm, weight {req.weight:.0f} kg, "
        f"bust {req.chest:.0f} cm, waist {req.waist:.0f} cm, hips {req.hip:.0f} cm{shape}. "
        "Wearing a plain fitted light-grey tank top and fitted light-grey shorts, "
        "simple white sneakers. Clean seamless warm beige studio background, soft even "
        "lighting, photorealistic, neutral friendly expression. Virtual mannequin base "
        "image for a clothing try-on app."
    )
    try:
        raw = await generate_image(prompt, aspect_ratio="9:16", model="nano_banana_pro")
    except Exception as e:  # noqa: BLE001
        return {"error": str(e)[:300]}

    # 壓縮到闊 480、JPEG，方便前端 localStorage 儲存
    img = Image.open(io.BytesIO(raw)).convert("RGB")
    if img.width > 480:
        img = img.resize((480, int(img.height * 480 / img.width)), Image.LANCZOS)
    buf = io.BytesIO()
    img.save(buf, format="JPEG", quality=82)
    b64 = base64.b64encode(buf.getvalue()).decode()
    return {"image": f"data:image/jpeg;base64,{b64}"}


if __name__ == "__main__":
    import uvicorn

    uvicorn.run(app, host="0.0.0.0", port=8123)
