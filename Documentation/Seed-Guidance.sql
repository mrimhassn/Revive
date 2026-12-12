/*
    ReVive — preliminary non-diagnostic guidance seed
    -------------------------------------------------
    Data-only and idempotent. This script inserts only rows that do not already
    exist for the same (RiskLevel, DisplayOrder) pair. It does not update or
    delete existing rows and does not change the schema.

    IMPORTANT: This content is general wellbeing information only. It is not
    medical advice, diagnosis, or an emergency service. It is preliminary
    content and must be reviewed and approved by the product/content owner
    before production use.

    Target: Microsoft SQL Server / LocalDB, database ReViveDB
    Columns: RiskLevel, Category, Title, Content, DisplayOrder
*/

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRANSACTION;

-- Low -----------------------------------------------------------------------
IF NOT EXISTS (SELECT 1 FROM dbo.Guidance WHERE RiskLevel = N'Low' AND DisplayOrder = 1)
    INSERT INTO dbo.Guidance (RiskLevel, Category, Title, Content, DisplayOrder)
    VALUES (N'Low', N'routine', N'Keep a steady routine',
            N'Small, consistent routines can help you stay balanced during busy study periods. Try to keep regular times for meals, rest, and short breaks where you can.',
            1);

IF NOT EXISTS (SELECT 1 FROM dbo.Guidance WHERE RiskLevel = N'Low' AND DisplayOrder = 2)
    INSERT INTO dbo.Guidance (RiskLevel, Category, Title, Content, DisplayOrder)
    VALUES (N'Low', N'social', N'Stay connected',
            N'Make time to check in with friends, classmates, or family. Sharing how your week is going can help you notice when you need a break.',
            2);

IF NOT EXISTS (SELECT 1 FROM dbo.Guidance WHERE RiskLevel = N'Low' AND DisplayOrder = 3)
    INSERT INTO dbo.Guidance (RiskLevel, Category, Title, Content, DisplayOrder)
    VALUES (N'Low', N'study', N'Plan balanced study blocks',
            N'Break study work into manageable blocks with short breaks. Adjust the plan if it feels unrealistic rather than pushing through without rest.',
            3);

-- Medium --------------------------------------------------------------------
IF NOT EXISTS (SELECT 1 FROM dbo.Guidance WHERE RiskLevel = N'Medium' AND DisplayOrder = 1)
    INSERT INTO dbo.Guidance (RiskLevel, Category, Title, Content, DisplayOrder)
    VALUES (N'Medium', N'stress', N'Pause and check in with yourself',
            N'When pressure builds, take a short pause and note what feels most demanding right now. Choose one small next step instead of trying to solve everything at once.',
            1);

IF NOT EXISTS (SELECT 1 FROM dbo.Guidance WHERE RiskLevel = N'Medium' AND DisplayOrder = 2)
    INSERT INTO dbo.Guidance (RiskLevel, Category, Title, Content, DisplayOrder)
    VALUES (N'Medium', N'sleep', N'Protect your rest',
            N'Aim for a consistent sleep and wake pattern where possible. If sleep is difficult, reduce late-night study or screen time and give yourself a wind-down period.',
            2);

IF NOT EXISTS (SELECT 1 FROM dbo.Guidance WHERE RiskLevel = N'Medium' AND DisplayOrder = 3)
    INSERT INTO dbo.Guidance (RiskLevel, Category, Title, Content, DisplayOrder)
    VALUES (N'Medium', N'support', N'Talk to someone you trust',
            N'Consider sharing what you are experiencing with a friend, family member, mentor, or campus support service. You do not have to manage everything alone.',
            3);

-- High ----------------------------------------------------------------------
IF NOT EXISTS (SELECT 1 FROM dbo.Guidance WHERE RiskLevel = N'High' AND DisplayOrder = 0)
    INSERT INTO dbo.Guidance (RiskLevel, Category, Title, Content, DisplayOrder)
    VALUES (N'High', N'safety', N'If you feel unsafe',
            N'If you feel unsafe or at immediate risk, contact local emergency services or someone you trust nearby. ReVive is not an emergency service and does not provide medical diagnosis.',
            0);

IF NOT EXISTS (SELECT 1 FROM dbo.Guidance WHERE RiskLevel = N'High' AND DisplayOrder = 1)
    INSERT INTO dbo.Guidance (RiskLevel, Category, Title, Content, DisplayOrder)
    VALUES (N'High', N'support', N'Reach out for support',
            N'Consider contacting a trusted person, campus wellbeing service, or local support service to talk about what you are experiencing. Asking for support is a practical next step.',
            1);

IF NOT EXISTS (SELECT 1 FROM dbo.Guidance WHERE RiskLevel = N'High' AND DisplayOrder = 2)
    INSERT INTO dbo.Guidance (RiskLevel, Category, Title, Content, DisplayOrder)
    VALUES (N'High', N'rest', N'Reduce pressure where you can',
            N'Where possible, lower non-essential demands and make space for rest. Prioritize one or two essential tasks and let other things wait.',
            2);

IF NOT EXISTS (SELECT 1 FROM dbo.Guidance WHERE RiskLevel = N'High' AND DisplayOrder = 3)
    INSERT INTO dbo.Guidance (RiskLevel, Category, Title, Content, DisplayOrder)
    VALUES (N'High', N'next_steps', N'Use your check-ins and reassessment',
            N'Keep using daily check-ins and complete your next assessment when the cooldown allows. These tools can help you notice changes over time and decide when to seek more support.',
            3);

COMMIT TRANSACTION;

SELECT RiskLevel, Category, Title, DisplayOrder
FROM dbo.Guidance
ORDER BY RiskLevel, DisplayOrder, Id;
