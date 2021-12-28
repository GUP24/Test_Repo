IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[bSwiftEmployeeInfo]') AND type in (N'U'))
BEGIN
CREATE TABLE [dbo].[bSwiftEmployeeInfo](
	[mapClientID] [int] NULL,
	[mapJobID] [int] NULL,
	[mapFileLoadLogID] [int] NULL,
	[clientID] [nvarchar](20) NULL,
	[userID] [nvarchar](20) NULL,
	[employeeID] [nvarchar](20) NULL,
	[payscheduleTypeLV] [nvarchar](20) NULL,
	[workPhone] [nvarchar](20) NULL,
	[employmentStatusLV] [nvarchar](20) NULL,
	[timeStatusLV] [nvarchar](19) NULL,
	[terminationDate] [nvarchar](19) NULL,
	[hireDate] [nvarchar](19) NULL,
	[TermReasonLV] [nvarchar](20) NULL,
	[WorkEmail] [nvarchar](50) NULL,
	[dateImported] [nvarchar](25) NULL
) ON [PRIMARY]
END
GO

/****** Object:  Index [IDX_UserId]    Script Date: 01/05/2011 11:25:33 ******/
IF NOT EXISTS (SELECT * FROM sys.indexes WHERE object_id = OBJECT_ID(N'[dbo].[bSwiftEmployeeInfo]') AND name = N'IDX_UserId')
CREATE NONCLUSTERED INDEX [IDX_UserId] ON [dbo].[bSwiftEmployeeInfo] 
(
	[userID] ASC
)WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY]
GO