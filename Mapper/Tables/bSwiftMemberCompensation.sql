IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[bSwiftMemberCompensation]') AND type in (N'U'))
BEGIN
CREATE TABLE [dbo].[bSwiftMemberCompensation](
	[mapClientID] [int] NULL,
	[mapJobID] [int] NULL,
	[mapFileLoadLogID] [int] NULL,
	[clientID] [nvarchar](20) NULL,
	[userID] [nvarchar](20) NULL,
	[annualSalary] [nvarchar](20) NULL,
	[benefitBaseSalary] [nvarchar](20) NULL,
	[hourlyRate] [nvarchar](20) NULL,
	[hoursPerWeek] [nvarchar](20) NULL,
	[effectiveDate] [nvarchar](19) NULL,
	[terminationDate] [nvarchar](19) NULL,
	[savedDateTime] [nvarchar](19) NULL,
	[removedDate] [nvarchar](19) NULL,
	[hourlyRate2] [nvarchar](20) NULL,
	[hoursPerWeek2] [nvarchar](20) NULL,
	[hourlyRate3] [nvarchar](20) NULL,
	[hoursPerWeek3] [nvarchar](20) NULL,
	[reasonForChangeLV] [nvarchar](20) NULL,
	[reasonForChange] [nvarchar](20) NULL,
	[userCompensationID] [nvarchar](20) NULL,
	[dateImported] [nvarchar](25) NULL
) ON [PRIMARY]
END
GO

/****** Object:  Index [IDX_UserId]    Script Date: 01/05/2011 11:25:33 ******/
IF NOT EXISTS (SELECT * FROM sys.indexes WHERE object_id = OBJECT_ID(N'[dbo].[bSwiftMemberCompensation]') AND name = N'IDX_UserId')
CREATE NONCLUSTERED INDEX [IDX_UserId] ON [dbo].[bSwiftMemberCompensation] 
(
	[userID] ASC
)
INCLUDE ( [hourlyRate],
[hourlyRate2],
[hourlyRate3]) WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY]
GO