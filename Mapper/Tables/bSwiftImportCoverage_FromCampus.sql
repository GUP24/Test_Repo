IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id = object_id(N'[dbo].[bSwiftImportCoverage_FromCampus]')
	and	Type = 'u')
	DROP TABLE [dbo].[bSwiftImportCoverage_FromCampus]

CREATE TABLE [dbo].[bSwiftImportCoverage_FromCampus] 
	(
	[mapRecordID]				bigint IDENTITY(1,1) NOT NULL,
	[mapDataChangeDate]			[dbo].[RecordChangeDate] NOT NULL,
	[mapJobsID]					int NOT NULL,
	[mapJobRunLogID]			int NOT NULL,
	[mapDirectionFlag]			int NOT NULL DEFAULT (1),
	[mapSystemID]				int NOT NULL,
	[mapClientID]				int NOT NULL,
	[mapRecordType]				varchar(10) NULL,
	[mapActionCode]				varchar(10) NULL,
	[mapErrorCode]				int NULL,	
	[ClientGroupID]				varchar(50) NULL,
	[ClientKey] 				varchar(50) NULL,
	[SubscriberID]				varchar(50) NULL,
	[MemberID]					varchar(50) NULL,
	
	
	[UserID]					varchar(20), 
	[GroupNumber]				varchar(30), 
	[LastName]					varchar(30),
	[FirstName]					varchar(30), 
	[MiddleInitial]				varchar(1),
	[SocialSecurityNumber]		varchar(11),
	 
	[BenefitPlanImportCode]		varchar(50),
	[EffectiveDate]				varchar(25),
	[TerminationDate]			varchar(25),
	[CostTierEffectiveDate]		varchar(25),
	[EmployeeCost]				varchar(12),
	[EmployerCost]				varchar(12),
	[CoverageTier]				varchar(5),
	[CoverageAmount1]			varchar(12),
	[CoverageAmount2]			varchar(12),
	[ChoiceText1]				varchar(100),
	[ChoiceText2]				varchar(100),
	[ChoiceText3]				varchar(100),
	[ChoiceText4]				varchar(100),
	[ChoiceText5]				varchar(100),
	[ChoiceText6]				varchar(100),
	[ChoiceText7]				varchar(100),
	[ChoiceText8]				varchar(100),
	[PerPayPeriodAmount1]		varchar(12),
	[PerPayPeriodAmount2]		varchar(12),
	[PreTaxPostTax]				varchar(5),
	[EnrollmentStatus]			varchar(10),
	[CampusProductsID]			varchar(5),
	[CampusOptionsID]			varchar(5),
	[CampusCoverageLevelsID]	varchar(5)
	 CONSTRAINT [PK_bSwiftImportCoverage_FromCampus] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
) ON [PRIMARY]
)
