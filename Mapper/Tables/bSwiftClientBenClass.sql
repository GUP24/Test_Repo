
IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[bSwiftClientBenClass]') AND type in (N'U'))
BEGIN
CREATE TABLE [dbo].[bSwiftClientBenClass](
	[mapClientID] [int] NULL,
	[mapJobID] [int] NULL,
	[mapFileLoadLogID] [int] NULL,
	[benefitClassID] [nvarchar](20) NULL,
	[clientID] [nvarchar](20) NULL,
	[benefitClassName] [nvarchar](20) NULL,
	[description] [nvarchar](100) NULL,
	[savedUserId] [nvarchar](20) NULL,
	[savedDateTime] [nvarchar](19) NULL,
	[clientID1] [nvarchar](20) NULL,
	[importCode] [nvarchar](20) NULL,
	[removedDate] [nvarchar](19) NULL,
	[benefitEligibleYN] [nvarchar](20) NULL,
	[dateImported] [nvarchar](25) NULL
) ON [PRIMARY]
END
