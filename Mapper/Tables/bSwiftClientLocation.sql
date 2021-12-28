BEGIN
CREATE TABLE [dbo].[bSwiftClientLocation](
	[mapClientID] [int] NULL,
	[mapJobID] [int] NULL,
	[mapFileLoadLogID] [int] NULL,
	[locationID] [nvarchar](20) NULL,
	[clientID] [nvarchar](20) NULL,
	[locationName] [nvarchar](20) NULL,
	[locationShortName] [nvarchar](20) NULL,
	[locationCode] [nvarchar](20) NULL,
	[savedUserId] [nvarchar](20) NULL,
	[savedDateTime] [nvarchar](19) NULL,
	[locationSubCode1] [nvarchar](20) NULL,
	[locationSubCode2] [nvarchar](20) NULL,
	[locationSubCode3] [nvarchar](20) NULL,
	[locationSubCode4] [nvarchar](20) NULL,
	[locationSubCode5] [nvarchar](20) NULL,
	[locationSubCode6] [nvarchar](20) NULL,
	[removedDate] [nvarchar](19) NULL,
	[inactiveYN] [nvarchar](20) NULL,
	[dateImported] [nvarchar](25) NULL
) ON [PRIMARY]
END