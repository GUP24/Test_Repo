IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[bSwiftMember]') AND type in (N'U'))
BEGIN
CREATE TABLE [dbo].[bSwiftMember](
	[mapClientID] [int] NULL,
	[mapJobID] [int] NULL,
	[mapFileLoadLogID] [int] NULL,
	[clientID] [nvarchar](20) NULL,
	[userID] [nvarchar](20) NULL,
	[ssn] [nvarchar](20) NULL,
	[lastName] [nvarchar](20) NULL,
	[firstName] [nvarchar](20) NULL,
	[middleInitial] [nvarchar](20) NULL,
	[birthDate] [nvarchar](19) NULL,
	[gender] [nvarchar](20) NULL,
	[disabledYN] [nvarchar](20) NULL,
	[medicareEligibleDate] [nvarchar](19) NULL,
	[smoker] [nvarchar](20) NULL,
	[maritalLV] [nvarchar](20) NULL,
	[addressLine1] [nvarchar](20) NULL,
	[addressLine2] [nvarchar](20) NULL,
	[city] [nvarchar](20) NULL,
	[stateCode] [nvarchar](20) NULL,
	[zip] [nvarchar](20) NULL,
	[homephone] [nvarchar](20) NULL,
	[countrycode] [nvarchar](20) NULL,
	[addressSavedDate] [nvarchar](19) NULL,
	[primaryUserID] [nvarchar](20) NULL,
	[relationshipLV] [nvarchar](20) NULL,
	[fullTimeStudentYN] [nvarchar](20) NULL,
	[EmpDep] [nvarchar](20) NULL,
	[Column1] [nvarchar](20) NULL,
	[Suffix] [nvarchar](20) NULL,
	[LoginName] [nvarchar](20) NULL,
	[AddressEffectiveDate] [nvarchar](19) NULL,
	[dateImported] [nvarchar](25) NULL
) ON [PRIMARY]
END
GO

/****** Object:  Index [IDX_ClientId_UserId]    Script Date: 01/05/2011 11:25:33 ******/
IF NOT EXISTS (SELECT * FROM sys.indexes WHERE object_id = OBJECT_ID(N'[dbo].[bSwiftMember]') AND name = N'IDX_ClientId_UserId')
CREATE NONCLUSTERED INDEX [IDX_ClientId_UserId] ON [dbo].[bSwiftMember] 
(
	[mapClientID] ASC,
	[userID] ASC
)WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY]
GO