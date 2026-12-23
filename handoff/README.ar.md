<div dir="rtl">

# handoff: خلّ Claude وCodex يشتغلون على نفس المشروع

إذا خلص حد Claude تكمل في Codex من نفس النقطة، وتقدر تشغّلهم الاثنين بنفس الوقت بدون تعارض.

## التركيب (مرة وحدة)

اكتب في Claude Code:

</div>

```
/plugin marketplace add Gnnee/awesome-claude-plugins
/plugin install handoff@awesome-claude-plugins
```

<div dir="rtl">

لازم يكون Git مركّب على الجهاز. على ويندوز حمّله من [هنا](https://git-scm.com/downloads/win).

## الاستخدام

**1. جهّز المشروع (مرة وحدة لكل مشروع):** افتح المشروع في Claude واكتب `/handoff:init`

**2. تبي تحوّل إلى Codex:** اكتب `/handoff:switch`، وبيعطيك سطر تلصقه في Codex.

**3. خلص الحد فجأة؟** افتح نفس المجلد في Codex واكتب «كمّل». Claude يكتب ملاحظاته أثناء الشغل، فبيعرف Codex وين وصل.

**4. رجع لك حد Claude؟** افتح نفس المجلد في Claude واكتب «كمّل».

**5. تبيهم يشتغلون بنفس الوقت:** اكتب `/handoff:parallel` ومعها المهمة اللي تبيها لـ Codex. بيسوي له مجلد خاص تفتحه في Codex.

**6. تبي تعرف من يسوي إيش:** اكتب `/handoff:status`

## انتبه

- لا تشغّل الاثنين في نفس المجلد بنفس الوقت. استخدم `/handoff:parallel`.
- اللي ينتقل هو حالة الشغل، مو المحادثة نفسها. إذا تبي المحادثة بعد، ركّب إضافة [OpenAI الرسمية](https://github.com/openai/codex-plugin-cc) واستخدم `/codex:transfer`.

</div>
