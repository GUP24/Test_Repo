IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[bSwiftMemberDept]') AND type in (N'U'))
BEGIN
CREATE TABLE [dbo].[bSwiftMemberDept](
	[mapClientID] [int] NULL,
	[mapJobID] [int] NULL,
	[mapFileLoadLogID] [int] NULL,
	[userID] [nvarchar](20) NULL,
	[userDepartmentID] [nvarchar](20) NULL,
	[clientID] [nvarchar](20) NULL,
	[DepartmentID] [nvarchar](20) NULL,
	[EffectiveDate] [nvarchar](19) NULL,
	[TerminationDate] [nvarchar](19) NULL,
	[savedDateTime] [nvarchar](19) NULL,
	[savedUserID] [nvarchar](20) NULL,
	[department2ID] [nvarchar](20) NULL,
	[department3ID] [nvarchar](20) NULL,
	[departmentPercent] [nvarchar](20) NULL,
	[department2Percent] [nvarchar](20) NULL,
	[department3Percent] [nvarchar](20) NULL,
	[dateImported] [nvarchar](25) NULL
) ON [PRIMARY]
END
GO

/****** Object:  Index [IDX_UserId]    Script Date: 01/05/2011 11:25:33 ******/
IF NOT EXISTS (SELECT * FROM sys.indexes WHERE object_id = OBJECT_ID(N'[dbo].[bSwiftMemberDept]') AND name = N'IDX_UserId')
CREATE NONCLUSTERED INDEX [IDX_UserId] ON [dbo].[bSwiftMemberDept] 
(
	[userID] ASC
)WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY]
GO