IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[bSwiftMemberLocation]') AND type in (N'U'))
BEGIN
CREATE TABLE [dbo].[bSwiftMemberLocation](
	[mapClientID] [int] NULL,
	[mapJobID] [int] NULL,
	[mapFileLoadLogID] [int] NULL,
	[clientID] [nvarchar](20) NULL,
	[userID] [nvarchar](20) NULL,
	[userLocationID] [nvarchar](20) NULL,
	[locationID] [nvarchar](20) NULL,
	[effectiveDate] [nvarchar](19) NULL,
	[terminationDate] [nvarchar](19) NULL,
	[savedDateTime] [nvarchar](19) NULL,
	[dateImported] [nvarchar](25) NULL
) ON [PRIMARY]
END
GO

/****** Object:  Index [IDX_UserId]    Script Date: 01/05/2011 11:25:33 ******/
IF NOT EXISTS (SELECT * FROM sys.indexes WHERE object_id = OBJECT_ID(N'[dbo].[bSwiftMemberLocation]') AND name = N'IDX_UserId')
CREATE NONCLUSTERED INDEX [IDX_UserId] ON [dbo].[bSwiftMemberLocation] 
(
	[userID] ASC
)WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY]
GO