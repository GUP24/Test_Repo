IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIOeEnroll]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIOeEnroll]
	

CREATE TABLE [dbo].[DataIOeEnroll](
	[mapRecordID]						bigint IDENTITY(1,1) NOT NULL,
	[mapDataChangeDate]					[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]							int NOT NULL,
	[mapJobRunLogID]					int NOT NULL,
	[mapDirectionFlag]					int NOT NULL DEFAULT (1),
	[mapSystemID]						int NOT NULL,
	[mapClientID]						int NOT NULL,
	[mapRecordType]						varchar(10) NULL DEFAULT ('eE'),
	[mapActionCode]						varchar(10) NULL,
	[mapErrorCode]						int NULL,	
	[ClientGroupID]						varchar(50) NULL,
	[ClientKey] 						varchar(50) NULL,
	[SubscriberID]						varchar(50) NOT NULL,
	[MemberID]							varchar(50) NOT NULL,
	
	[eEnroll2]							varchar(10) NULL,
	[PolicyNumber]						varchar(20) NULL,
	[Division]							varchar(10) NULL,
	[eeMemberID]						varchar(20) NULL,
	[PriDiv]							varchar(10) NULL,
	[DOH]								varchar(25) NULL,
	[Salary]							varchar(20) NULL,
	[SalaryMode]						varchar(1) NULL,
	[Hours]								varchar(20) NULL,
	[TermDate]							varchar(25) NULL,
	[TermReason]						varchar(2) NULL,
	[NewMemberID]						varchar(20) NULL,
	[FirstName]							varchar(30) NULL,
	[MiddleName]						varchar(30) NULL,
	[LastName]							varchar(30) NULL,
	[Suffix]							varchar(10) NULL,
	[Gender]							varchar(1) NULL,
	[DOB]								varchar(25) NULL,
	[SpouseFirstName]					varchar(30) NULL,
	[SpouseGDR]							varchar(1) NULL,
	[SpouseDOB]							varchar(25) NULL,
	[Tobacco]							varchar(1) NULL,
	[TobaccoChangeDate]					varchar(25) NULL,
	[PayrollFrequency]					varchar(10) NULL,
	[PayrollDeductionStartDate]			varchar(25) NULL,
	[Class]								varchar(20) NULL,
	[SignatureDate]						varchar(25) NULL,
	[EffectiveDate]						varchar(25) NULL,
	[SpouseCoverage]					varchar(1) NULL,
	[ChildCoverage]						varchar(1) NULL,
	[ADDType]							varchar(1) NULL,
	
	[BenefitID1]						varchar(30) NULL,
	[PlanCode1]							varchar(10) NULL,
	[BenefitQualifyingDate1]			varchar(25) NULL,
	[BenfitTermDate1]					varchar(25) NULL,
	[BenefitSelectionAmount1]			varchar(20) NULL,
	[BenefitSelection1]					varchar(10) NULL,
	
	[BenefitID2]						varchar(30) NULL,
	[PlanCode2]							varchar(10) NULL,
	[BenefitQualifyingDate2]			varchar(25) NULL,
	[BenfitTermDate2]					varchar(25) NULL,
	[BenefitSelectionAmount2]			varchar(20) NULL,
	[BenefitSelection2]					varchar(10) NULL,
	
	[BenefitID3]						varchar(30) NULL,
	[PlanCode3]							varchar(10) NULL,
	[BenefitQualifyingDate3]			varchar(25) NULL,
	[BenfitTermDate3]					varchar(25) NULL,
	[BenefitSelectionAmount3]			varchar(20) NULL,
	[BenefitSelection3]					varchar(10) NULL,
	
	[BenefitID4]						varchar(30) NULL,
	[PlanCode4]							varchar(10) NULL,
	[BenefitQualifyingDate4]			varchar(25) NULL,
	[BenfitTermDate4]					varchar(25) NULL,
	[BenefitSelectionAmount4]			varchar(20) NULL,
	[BenefitSelection4]					varchar(10) NULL,
	
	[BenefitID5]						varchar(30) NULL,
	[PlanCode5]							varchar(10) NULL,
	[BenefitQualifyingDate5]			varchar(25) NULL,
	[BenfitTermDate5]					varchar(25) NULL,
	[BenefitSelectionAmount5]			varchar(20) NULL,
	[BenefitSelection5]					varchar(10) NULL,
	
	[BenefitID6]						varchar(30) NULL,
	[PlanCode6]							varchar(10) NULL,
	[BenefitQualifyingDate6]			varchar(25) NULL,
	[BenfitTermDate6]					varchar(25) NULL,
	[BenefitSelectionAmount6]			varchar(20) NULL,
	[BenefitSelection6]					varchar(10) NULL,
		
	 CONSTRAINT [PK_DataIOeEnroll] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
) ON [PRIMARY]
)


CREATE CLUSTERED INDEX IX_DataIOeEnroll ON DataIOeEnroll (MemberID, SubscriberID, mapJobID)

CREATE NONCLUSTERED INDEX IX_DataIOeEnroll_MemberID ON DataIOeEnroll (mapJobID, mapDirectionFlag) INCLUDE (MemberID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOeEnroll]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOeEnroll]
	

CREATE TABLE [dbo].[ArchiveDataIOeEnroll](
	[mapRecordID]						bigint NULL,
	[mapArchiveBeginDate]				smalldatetime NULL,
	[mapArchiveEndDate]					smalldatetime NULL,
	[mapDataChangeDate]					[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]							int NOT NULL,
	[mapJobRunLogID]					int NOT NULL,
	[mapDirectionFlag]					int NOT NULL,
	[mapSystemID]						int NOT NULL,
	[mapClientID]						int NOT NULL,
	[mapRecordType]						varchar(10) NULL DEFAULT ('eE'),
	[mapActionCode]						varchar(10) NULL,
	[mapErrorCode]						int NULL,
	[mapArchiveBeginLogID]				int NOT NULL,
	[mapArchiveEndLogID]				int NOT NULL,
	[mapArchiveDeleteLogID]				int NULL,
	[mapArchiveIsCurrent]				bit NOT NULL,
	[mapArchiveIsDeleted]				bit NOT NULL,	
	[ClientGroupID]						varchar(50) NULL,
	[ClientKey] 						varchar(50) NULL,
	[SubscriberID]						varchar(50) NOT NULL,
	[MemberID]							varchar(50) NOT NULL,
	
	[eEnroll2]							varchar(10) NULL,
	[PolicyNumber]						varchar(20) NULL,
	[Division]							varchar(10) NULL,
	[eeMemberID]						varchar(20) NULL,
	[PriDiv]							varchar(10) NULL,
	[DOH]								varchar(25) NULL,
	[Salary]							varchar(20) NULL,
	[SalaryMode]						varchar(1) NULL,
	[Hours]								varchar(20) NULL,
	[TermDate]							varchar(25) NULL,
	[TermReason]						varchar(2) NULL,
	[NewMemberID]						varchar(20) NULL,
	[FirstName]							varchar(30) NULL,
	[MiddleName]						varchar(30) NULL,
	[LastName]							varchar(30) NULL,
	[Suffix]							varchar(10) NULL,
	[Gender]							varchar(1) NULL,
	[DOB]								varchar(25) NULL,
	[SpouseFirstName]					varchar(30) NULL,
	[SpouseGDR]							varchar(1) NULL,
	[SpouseDOB]							varchar(25) NULL,
	[Tobacco]							varchar(1) NULL,
	[TobaccoChangeDate]					varchar(25) NULL,
	[PayrollFrequency]					varchar(10) NULL,
	[PayrollDeductionStartDate]			varchar(25) NULL,
	[Class]								varchar(20) NULL,
	[SignatureDate]						varchar(25) NULL,
	[EffectiveDate]						varchar(25) NULL,
	[SpouseCoverage]					varchar(1) NULL,
	[ChildCoverage]						varchar(1) NULL,
	[ADDType]							varchar(1) NULL,
	
	[BenefitID1]						varchar(30) NULL,
	[PlanCode1]							varchar(10) NULL,
	[BenefitQualifyingDate1]			varchar(25) NULL,
	[BenfitTermDate1]					varchar(25) NULL,
	[BenefitSelectionAmount1]			varchar(20) NULL,
	[BenefitSelection1]					varchar(10) NULL,
	
	[BenefitID2]						varchar(30) NULL,
	[PlanCode2]							varchar(10) NULL,
	[BenefitQualifyingDate2]			varchar(25) NULL,
	[BenfitTermDate2]					varchar(25) NULL,
	[BenefitSelectionAmount2]			varchar(20) NULL,
	[BenefitSelection2]					varchar(10) NULL,
	
	[BenefitID3]						varchar(30) NULL,
	[PlanCode3]							varchar(10) NULL,
	[BenefitQualifyingDate3]			varchar(25) NULL,
	[BenfitTermDate3]					varchar(25) NULL,
	[BenefitSelectionAmount3]			varchar(20) NULL,
	[BenefitSelection3]					varchar(10) NULL,
	
	[BenefitID4]						varchar(30) NULL,
	[PlanCode4]							varchar(10) NULL,
	[BenefitQualifyingDate4]			varchar(25) NULL,
	[BenfitTermDate4]					varchar(25) NULL,
	[BenefitSelectionAmount4]			varchar(20) NULL,
	[BenefitSelection4]					varchar(10) NULL,
	
	[BenefitID5]						varchar(30) NULL,
	[PlanCode5]							varchar(10) NULL,
	[BenefitQualifyingDate5]			varchar(25) NULL,
	[BenfitTermDate5]					varchar(25) NULL,
	[BenefitSelectionAmount5]			varchar(20) NULL,
	[BenefitSelection5]					varchar(10) NULL,
	
	[BenefitID6]						varchar(30) NULL,
	[PlanCode6]							varchar(10) NULL,
	[BenefitQualifyingDate6]			varchar(25) NULL,
	[BenfitTermDate6]					varchar(25) NULL,
	[BenefitSelectionAmount6]			varchar(20) NULL,
	[BenefitSelection6]					varchar(10) NULL
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOeEnroll ON ArchiveDataIOeEnroll (MemberID, SubscriberID, mapJobID)	

CREATE NONCLUSTERED INDEX IX_ArchiveDataIOeEnroll_MemberID ON ArchiveDataIOeEnroll (mapJobID, mapDirectionFlag) INCLUDE (MemberID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOeEnrollHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOeEnrollHistory]
	

CREATE TABLE [dbo].[ArchiveDataIOeEnrollHistory](
	[mapRecordID]						bigint IDENTITY(1,1) NOT NULL,
	[mapArchiveBeginDate]				smalldatetime NULL,
	[mapArchiveEndDate]					smalldatetime NULL,
	[mapDataChangeDate]					[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]							int NOT NULL,
	[mapJobRunLogID]					int NOT NULL,
	[mapDirectionFlag]					int NOT NULL,
	[mapSystemID]						int NOT NULL,
	[mapClientID]						int NOT NULL,
	[mapRecordType]						varchar(10) NULL DEFAULT ('eE'),
	[mapActionCode]						varchar(10) NULL,
	[mapErrorCode]						int NULL,
	[mapArchiveBeginLogID]				int NOT NULL,
	[mapArchiveEndLogID]				int NOT NULL,
	[mapArchiveDeleteLogID]				int NULL,
	[mapArchiveIsCurrent]				bit NOT NULL,
	[mapArchiveIsDeleted]				bit NOT NULL,	
	[ClientGroupID]						varchar(50) NULL,
	[ClientKey] 						varchar(50) NULL,
	[SubscriberID]						varchar(50) NOT NULL,
	[MemberID]							varchar(50) NOT NULL,
	
	[eEnroll2]							varchar(10) NULL,
	[PolicyNumber]						varchar(20) NULL,
	[Division]							varchar(10) NULL,
	[eeMemberID]						varchar(20) NULL,
	[PriDiv]							varchar(10) NULL,
	[DOH]								varchar(25) NULL,
	[Salary]							varchar(20) NULL,
	[SalaryMode]						varchar(1) NULL,
	[Hours]								varchar(20) NULL,
	[TermDate]							varchar(25) NULL,
	[TermReason]						varchar(2) NULL,
	[NewMemberID]						varchar(20) NULL,
	[FirstName]							varchar(30) NULL,
	[MiddleName]						varchar(30) NULL,
	[LastName]							varchar(30) NULL,
	[Suffix]							varchar(10) NULL,
	[Gender]							varchar(1) NULL,
	[DOB]								varchar(25) NULL,
	[SpouseFirstName]					varchar(30) NULL,
	[SpouseGDR]							varchar(1) NULL,
	[SpouseDOB]							varchar(25) NULL,
	[Tobacco]							varchar(1) NULL,
	[TobaccoChangeDate]					varchar(25) NULL,
	[PayrollFrequency]					varchar(10) NULL,
	[PayrollDeductionStartDate]			varchar(25) NULL,
	[Class]								varchar(20) NULL,
	[SignatureDate]						varchar(25) NULL,
	[EffectiveDate]						varchar(25) NULL,
	[SpouseCoverage]					varchar(1) NULL,
	[ChildCoverage]						varchar(1) NULL,
	[ADDType]							varchar(1) NULL,
	
	[BenefitID1]						varchar(30) NULL,
	[PlanCode1]							varchar(10) NULL,
	[BenefitQualifyingDate1]			varchar(25) NULL,
	[BenfitTermDate1]					varchar(25) NULL,
	[BenefitSelectionAmount1]			varchar(20) NULL,
	[BenefitSelection1]					varchar(10) NULL,
	
	[BenefitID2]						varchar(30) NULL,
	[PlanCode2]							varchar(10) NULL,
	[BenefitQualifyingDate2]			varchar(25) NULL,
	[BenfitTermDate2]					varchar(25) NULL,
	[BenefitSelectionAmount2]			varchar(20) NULL,
	[BenefitSelection2]					varchar(10) NULL,
	
	[BenefitID3]						varchar(30) NULL,
	[PlanCode3]							varchar(10) NULL,
	[BenefitQualifyingDate3]			varchar(25) NULL,
	[BenfitTermDate3]					varchar(25) NULL,
	[BenefitSelectionAmount3]			varchar(20) NULL,
	[BenefitSelection3]					varchar(10) NULL,
	
	[BenefitID4]						varchar(30) NULL,
	[PlanCode4]							varchar(10) NULL,
	[BenefitQualifyingDate4]			varchar(25) NULL,
	[BenfitTermDate4]					varchar(25) NULL,
	[BenefitSelectionAmount4]			varchar(20) NULL,
	[BenefitSelection4]					varchar(10) NULL,
	
	[BenefitID5]						varchar(30) NULL,
	[PlanCode5]							varchar(10) NULL,
	[BenefitQualifyingDate5]			varchar(25) NULL,
	[BenfitTermDate5]					varchar(25) NULL,
	[BenefitSelectionAmount5]			varchar(20) NULL,
	[BenefitSelection5]					varchar(10) NULL,
	
	[BenefitID6]						varchar(30) NULL,
	[PlanCode6]							varchar(10) NULL,
	[BenefitQualifyingDate6]			varchar(25) NULL,
	[BenfitTermDate6]					varchar(25) NULL,
	[BenefitSelectionAmount6]			varchar(20) NULL,
	[BenefitSelection6]					varchar(10) NULL,
	 CONSTRAINT [PK_ArchiveDataIOeEnrollHistory] PRIMARY KEY NONCLUSTERED 
(
	[mapRecordID] ASC
) ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOeEnrollHistory ON ArchiveDataIOeEnrollHistory (MemberID, SubscriberID, mapJobID)

CREATE NONCLUSTERED INDEX IX_ArchiveDataIOeEnrollHistory_MemberID ON ArchiveDataIOeEnrollHistory (mapJobID, mapDirectionFlag) INCLUDE (MemberID)