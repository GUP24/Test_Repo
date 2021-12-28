/****** Object:  Table [dbo].[bSwiftBenefitCoverage]    Script Date: 01/05/2011 11:25:33 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[bSwiftBenefitCoverage]') AND type in (N'U'))
BEGIN
CREATE TABLE [dbo].[bSwiftBenefitCoverage](
	[mapClientID] [int] NULL,
	[mapJobID] [int] NULL,
	[mapFileLoadLogID] [int] NULL,
	[enrollID] [nvarchar](20) NULL,
	[userID] [nvarchar](20) NULL,
	[coverageEffectiveDate] [nvarchar](19) NULL,
	[coverageTerminationDate] [nvarchar](19) NULL,
	[eSignatureDate] [nvarchar](19) NULL,
	[planID] [nvarchar](20) NULL,
	[planName] [nvarchar](20) NULL,
	[tierLV] [nvarchar](20) NULL,
	[enrollchoicev] [nvarchar](20) NULL,
	[benefitPlanTypeID] [nvarchar](20) NULL,
	[choiceAmt1] [nvarchar](20) NULL,
	[choiceAmt2] [nvarchar](20) NULL,
	[choiceText1] [nvarchar](20) NULL,
	[choiceText2] [nvarchar](20) NULL,
	[choiceText3] [nvarchar](20) NULL,
	[choiceText4] [nvarchar](20) NULL,
	[choiceText5] [nvarchar](20) NULL,
	[choiceText6] [nvarchar](20) NULL,
	[choiceText7] [nvarchar](20) NULL,
	[choiceText8] [nvarchar](20) NULL,
	[enrollTypeLV] [nvarchar](20) NULL,
	[removedDate] [nvarchar](19) NULL,
	[perPayPeriod] [nvarchar](20) NULL,
	[perPayPeriod2] [nvarchar](20) NULL,
	[eeCost] [nvarchar](20) NULL,
	[erCost] [nvarchar](20) NULL,
	[savedDateTime] [nvarchar](19) NULL,
	[effectiveDate] [nvarchar](19) NULL,
	[terminationDate] [nvarchar](19) NULL,
	[vendorID] [nvarchar](20) NULL,
	[dateImported] [nvarchar](25) NULL
) ON [PRIMARY]
END
GO

/****** Object:  Index [IDX_UserId_PlanId_RemoveDate]    Script Date: 01/05/2011 11:25:33 ******/
IF NOT EXISTS (SELECT * FROM sys.indexes WHERE object_id = OBJECT_ID(N'[dbo].[bSwiftBenefitCoverage]') AND name = N'IDX_UserId_PlanId_RemoveDate')
CREATE NONCLUSTERED INDEX [IDX_UserId_PlanId_RemoveDate] ON [dbo].[bSwiftBenefitCoverage] 
(
	[userID] ASC,
	[planID] ASC,
	[removedDate] ASC
)WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY]
GO