IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[bSwiftClientDivision]') AND type in (N'U'))
BEGIN
CREATE TABLE [dbo].[bSwiftClientDivision](
	[mapClientID] [int] NULL,
	[mapJobID] [int] NULL,
	[mapFileLoadLogID] [int] NULL,
	[divisionID] [nvarchar](20) NULL,
	[clientID] [nvarchar](20) NULL,
	[divisionName] [nvarchar](20) NULL,
	[divisionShortName] [nvarchar](20) NULL,
	[divisionCode] [nvarchar](20) NULL,
	[savedUserId] [nvarchar](20) NULL,
	[savedDateTime] [nvarchar](19) NULL,
	[divisionSubCode1] [nvarchar](20) NULL,
	[divisionSubCode2] [nvarchar](20) NULL,
	[divisionSubCode3] [nvarchar](20) NULL,
	[removedDate] [nvarchar](19) NULL,
	[inactiveYN] [nvarchar](20) NULL,
	[dateImported] [nvarchar](25) NULL
) ON [PRIMARY]
END