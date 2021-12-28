IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[bSwiftMemberPlanQuestionAnswer]') AND type in (N'U'))
BEGIN
CREATE TABLE [dbo].[bSwiftMemberPlanQuestionAnswer](
	[mapClientID] [int] NULL,
	[mapJobID] [int] NULL,
	[mapFileLoadLogID] [int] NULL,
	[UserQuestionID] [nvarchar](20) NULL,
	[UserID] [nvarchar](20) NULL,
	[PlanID] [nvarchar](20) NULL,
	[PlanQuestionID] [nvarchar](20) NULL,
	[Question] [nvarchar](20) NULL,
	[Answer] [nvarchar](20) NULL,
	[SavedDateTime] [nvarchar](19) NULL,
	[dateImported] [nvarchar](25) NULL
) ON [PRIMARY]
END
GO