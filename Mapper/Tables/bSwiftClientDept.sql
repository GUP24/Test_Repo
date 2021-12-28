IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[bSwiftClientDept]') AND type in (N'U'))
BEGIN
CREATE TABLE [dbo].[bSwiftClientDept](
	[mapClientID] [int] NULL,
	[mapJobID] [int] NULL,
	[mapFileLoadLogID] [int] NULL,
	[departmentID] [nvarchar](20) NULL,
	[clientID] [nvarchar](20) NULL,
	[departmentName] [nvarchar](20) NULL,
	[departmentShortName] [nvarchar](20) NULL,
	[departmentCode] [nvarchar](20) NULL,
	[savedUserId] [nvarchar](20) NULL,
	[savedDateTime] [nvarchar](19) NULL,
	[departmentSubCode1] [nvarchar](20) NULL,
	[departmentSubCode2] [nvarchar](20) NULL,
	[departmentSubCode3] [nvarchar](20) NULL,
	[inactiveYN] [nvarchar](20) NULL,
	[removedDate] [nvarchar](19) NULL,
	[dateImported] [nvarchar](25) NULL
) ON [PRIMARY]
END