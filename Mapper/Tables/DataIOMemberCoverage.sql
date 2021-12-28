IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIOMemberCoverage]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIOMemberCoverage]
	

CREATE TABLE [dbo].[DataIOMemberCoverage](
	[mapRecordID] [bigint] IDENTITY(1,1) NOT NULL,
	[mapDataChangeDate] [dbo].[RecordChangeDate] NOT NULL,
	[mapJobID] [int] NOT NULL,
	[mapJobRunLogID] [int] NOT NULL,
	[mapDirectionFlag] [int] NOT NULL DEFAULT ((1)),
	[mapSystemID] [int] NOT NULL,
	[mapClientID] [int] NOT NULL,
	[mapRecordType] [varchar](10) NULL DEFAULT ('MC'),
	[mapActionCode] [varchar](10) NULL,
	[mapErrorCode] [int] NULL,
	[ClientGroupID] [varchar](50) NULL,
	[ClientKey] [varchar](50) NULL,
	[SubscriberID] [varchar](50) NOT NULL,
	[MemberID] [varchar](50) NOT NULL,
	[EnrollID] [varchar](50) NULL,
	[NextYearCoverageFlag] [int] NULL DEFAULT ((0)),
	[PendingCoverageFlag] [int] NULL DEFAULT ((0)),
	[EnrollmentStatusCode] [varchar](50) NULL,
	[BenefitID] [varchar](50) NULL,
	[PlanID] [varchar](50) NULL,
	[TierID] [varchar](50) NULL,
	[SignatureDate] [smalldatetime] NULL,
	[CoverageBeginDate] [smalldatetime] NULL,
	[CoverageChangeDate] [smalldatetime] NULL,
	[CoverageCostChangeDate] [smalldatetime] NULL,
	[CoverageEndDate] [smalldatetime] NULL,
	[AssignmentDate] [smalldatetime] NULL,
	[TerminationAssignmentDate] [smalldatetime] NULL,
	[EventDate] [smalldatetime] NULL,
	[EventName] [varchar](100) NULL,
	[ElectionTypeCode] [varchar](50) NULL,
	[TaxFlag] [int] NULL,
	[PayPeriodCost1] [decimal](12, 2) NULL,
	[PayPeriodCost2] [decimal](12, 2) NULL,
	[SubscriberCost] [decimal](12, 2) NULL,
	[EmployerCost] [decimal](12, 2) NULL,
	[MonthlyPremium] [decimal](12, 2) NULL,
	[CoverageAmount1] [decimal](12, 2) NULL,
	[CoverageAmount2] [decimal](12, 2) NULL,
	[VolumeAge] [int] NULL,
	[GoalAmount] [decimal](12, 2) NULL,
	[Credits] [decimal](12, 2) NULL,
	[PaidThroughDate] [smalldatetime] NULL,
	[PriorMonthCoverage] [int] NULL,
	[BillingCode] [varchar](50) NULL,
	[CoverageCOBRAFlag] [int] NULL,
	[ProductStartDate] [smalldatetime] NULL,
	[CarrierStartDate] [smalldatetime] NULL,
	[CarrierTerminationDate] [smalldatetime] NULL,
	[ProdOptCovTerminationDate] [smalldatetime] NULL,
	[PCP1Name] [varchar](100) NULL,
	[PCP2Name] [varchar](100) NULL,
	[EstablishedPCP1Patient] [int] NULL,
	[EstablishedPCP2Patient] [int] NULL,
	[TerminationDate] [datetime] NULL,
	[ChoiceAmt1] [varchar](100) NULL,
	[ChoiceAmt2] [varchar](100) NULL,
	[ChoiceText1] [varchar](100) NULL,
	[ChoiceText2] [varchar](100) NULL,
	[ChoiceText3] [varchar](100) NULL,
	[ChoiceText4] [varchar](100) NULL,
	[ChoiceText5] [varchar](100) NULL,
	[ChoiceText6] [varchar](100) NULL,
	[ChoiceText7] [varchar](100) NULL,
	[ChoiceText8] [varchar](100) NULL,
 CONSTRAINT [PK_DataIOMemberCoverage] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
)WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY]
) ON [PRIMARY]

GO

CREATE CLUSTERED INDEX IX_DataIOMemberCoverage	ON DataIOMemberCoverage (MemberID, BenefitID, mapJobID)		--, mapDirectionFlag
--	DROP INDEX IX_DataIOMemberCoverage	ON DataIOMemberCoverage

CREATE INDEX IX_DataIOMemberCoverage_MemberID			ON DataIOMemberCoverage (mapJobID, mapDirectionFlag) INCLUDE (MemberID)

--CREATE INDEX IX_DataIOMemberCoverage_mapJobID			ON DataIOMemberCoverage (mapJobID)
--CREATE INDEX IX_DataIOMemberCoverage_mapDirectionFlag	ON DataIOMemberCoverage (mapDirectionFlag)
--CREATE INDEX IX_DataIOMemberCoverage_mapClientID		ON DataIOMemberCoverage (mapClientID)
--CREATE INDEX IX_DataIOMemberCoverage_BenefitID			ON DataIOMemberCoverage (BenefitID)

--DROP INDEX IX_DataIOMemberCoverage_mapJobID			ON DataIOMemberCoverage
--DROP INDEX IX_DataIOMemberCoverage_mapDirectionFlag	ON DataIOMemberCoverage
--DROP INDEX IX_DataIOMemberCoverage_mapClientID		ON DataIOMemberCoverage
--DROP INDEX IX_DataIOMemberCoverage_MemberID			ON DataIOMemberCoverage
--DROP INDEX IX_DataIOMemberCoverage_BenefitID			ON DataIOMemberCoverage



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOMemberCoverage]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOMemberCoverage]
	

CREATE TABLE [dbo].[ArchiveDataIOMemberCoverage](
	[mapRecordID]					bigint NULL,
	[mapArchiveBeginDate]			smalldatetime NULL,
	[mapArchiveEndDate]				smalldatetime NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,
	[mapArchiveBeginLogID]			int NOT NULL,
	[mapArchiveEndLogID]			int NOT NULL,
	[mapArchiveDeleteLogID]			int NULL,
	[mapArchiveIsCurrent]			bit NOT NULL,
	[mapArchiveIsDeleted]			bit NOT NULL,	
	[ClientGroupID]					varchar(50) NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NOT NULL,
	[MemberID]						varchar(50) NOT NULL,
	[EnrollID]						varchar(50) NULL,
	[NextYearCoverageFlag]			int NULL,
	[PendingCoverageFlag]			int NULL,
	[EnrollmentStatusCode]			varchar(50) NULL,
	[BenefitID]						varchar(50) NULL,
	[PlanID] 						varchar(50) NULL,
	[TierID]						varchar(50) NULL,
	[SignatureDate]		 			smalldatetime NULL,
	[CoverageBeginDate]				smalldatetime NULL,
	[CoverageChangeDate]			smalldatetime NULL,
	[CoverageCostChangeDate]		smalldatetime NULL,
	[CoverageEndDate]				smalldatetime NULL,
	[AssignmentDate]				smalldatetime NULL,
	[TerminationAssignmentDate] 	smalldatetime NULL,
	[EventDate] 					smalldatetime NULL,
	[EventName]						varchar(100) NULL,
	[ElectionTypeCode]				varchar(50) NULL,
	[TaxFlag]						int NULL,
	[PayPeriodCost1]				decimal (12, 2) NULL,
	[PayPeriodCost2]				decimal (12, 2) NULL,
	[SubscriberCost]				decimal (12, 2) NULL,
	[EmployerCost]					decimal (12, 2) NULL,
	[MonthlyPremium] 				decimal (12, 2) NULL,
	[CoverageAmount1]				decimal (12, 2) NULL,
	[CoverageAmount2]				decimal (12, 2) NULL,
	[VolumeAge]						int NULL,
	[GoalAmount]					decimal (12, 2) NULL,
	[Credits]						decimal (12, 2) NULL,
	[PaidThroughDate]				smalldatetime NULL,
	[PriorMonthCoverage]			int NULL,
	[BillingCode]					varchar(50) NULL,
	[CoverageCOBRAFlag]				int NULL,
	[ProductStartDate]				smalldatetime NULL,
	[CarrierStartDate]				smalldatetime NULL,
	[CarrierTerminationDate]		smalldatetime NULL,
	[ProdOptCovTerminationDate]		smalldatetime NULL,
	[PCP1Name]						varchar(100) NULL,
	[PCP2Name]						varchar(100) NULL,
	[EstablishedPCP1Patient]		int NULL,
	[EstablishedPCP2Patient]		int NULL,
	[ChoiceAmt1]					varchar(100) NULL,
	[ChoiceAmt2]					varchar(100) NULL,
	[ChoiceText1] 					varchar(100) NULL,
	[ChoiceText2] 					varchar(100) NULL,
	[ChoiceText3] 					varchar(100) NULL,
	[ChoiceText4] 					varchar(100) NULL,
	[ChoiceText5] 					varchar(100) NULL,
	[ChoiceText6] 					varchar(100) NULL,
	[ChoiceText7] 					varchar(100) NULL,
	[ChoiceText8] 					varchar(100) NULL
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOMemberCoverage	ON ArchiveDataIOMemberCoverage (MemberID, BenefitID, mapJobID)		--, mapDirectionFlag
--	DROP INDEX IX_ArchiveDataIOMemberCoverage	ON ArchiveDataIOMemberCoverage

CREATE INDEX IX_ArchiveDataIOMemberCoverage_MemberID	ON ArchiveDataIOMemberCoverage (mapJobID, mapDirectionFlag) INCLUDE (MemberID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOMemberCoverageHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOMemberCoverageHistory]
	

CREATE TABLE [dbo].[ArchiveDataIOMemberCoverageHistory](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL,
	[mapArchiveBeginDate]			smalldatetime NULL,
	[mapArchiveEndDate]				smalldatetime NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,
	[mapArchiveBeginLogID]			int NOT NULL,
	[mapArchiveEndLogID]			int NOT NULL,
	[mapArchiveDeleteLogID]			int NULL,
	[mapArchiveIsCurrent]			bit NOT NULL,
	[mapArchiveIsDeleted]			bit NOT NULL,	
	[ClientGroupID]					varchar(50) NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NOT NULL,
	[MemberID]						varchar(50) NOT NULL,
	[EnrollID]						varchar(50) NULL,
	[NextYearCoverageFlag]			int NULL,
	[PendingCoverageFlag]			int NULL,
	[EnrollmentStatusCode]			varchar(50) NULL,
	[BenefitID]						varchar(50) NULL,
	[PlanID] 						varchar(50) NULL,
	[TierID]						varchar(50) NULL,
	[SignatureDate]		 			smalldatetime NULL,
	[CoverageBeginDate]				smalldatetime NULL,
	[CoverageChangeDate]			smalldatetime NULL,
	[CoverageCostChangeDate]		smalldatetime NULL,
	[CoverageEndDate]				smalldatetime NULL,
	[AssignmentDate]				smalldatetime NULL,
	[TerminationAssignmentDate] 	smalldatetime NULL,
	[EventDate] 					smalldatetime NULL,
	[EventName]						varchar(100) NULL,
	[ElectionTypeCode]				varchar(50) NULL,
	[TaxFlag]						int NULL,
	[PayPeriodCost1]				decimal (12, 2) NULL,
	[PayPeriodCost2]				decimal (12, 2) NULL,
	[SubscriberCost]				decimal (12, 2) NULL,
	[EmployerCost]					decimal (12, 2) NULL,
	[MonthlyPremium] 				decimal (12, 2) NULL,
	[CoverageAmount1]				decimal (12, 2) NULL,
	[CoverageAmount2]				decimal (12, 2) NULL,
	[VolumeAge]						int NULL,
	[GoalAmount]					decimal (12, 2) NULL,
	[Credits]						decimal (12, 2) NULL,
	[PaidThroughDate]				smalldatetime NULL,
	[PriorMonthCoverage]			int NULL,
	[BillingCode]					varchar(50) NULL,
	[CoverageCOBRAFlag]				int NULL,
	[ProductStartDate]				smalldatetime NULL,
	[CarrierStartDate]				smalldatetime NULL,
	[CarrierTerminationDate]		smalldatetime NULL,
	[ProdOptCovTerminationDate]		smalldatetime NULL,
	[PCP1Name]						varchar(100) NULL,
	[PCP2Name]						varchar(100) NULL,
	[EstablishedPCP1Patient]		int NULL,
	[EstablishedPCP2Patient]		int NULL,
	[ChoiceAmt1]					varchar(100) NULL,
	[ChoiceAmt2]					varchar(100) NULL,
	[ChoiceText1] 					varchar(100) NULL,
	[ChoiceText2] 					varchar(100) NULL,
	[ChoiceText3] 					varchar(100) NULL,
	[ChoiceText4] 					varchar(100) NULL,
	[ChoiceText5] 					varchar(100) NULL,
	[ChoiceText6] 					varchar(100) NULL,
	[ChoiceText7] 					varchar(100) NULL,
	[ChoiceText8] 					varchar(100) NULL,
	CONSTRAINT [PK_ArchiveDataIOMemberCoverageHistory] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
) ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOMemberCoverageHistory	ON ArchiveDataIOMemberCoverageHistory (MemberID, BenefitID, mapJobID)		--, mapDirectionFlag
--	DROP INDEX IX_ArchiveDataIOMemberCoverageHistory	ON ArchiveDataIOMemberCoverageHistory

CREATE INDEX IX_ArchiveDataIOMemberCoverageHistory_MemberID	ON ArchiveDataIOMemberCoverageHistory (mapJobID, mapDirectionFlag) INCLUDE (MemberID)