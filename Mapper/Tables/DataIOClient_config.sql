/****************************
	DataIOClientDivision
****************************/

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIOClientDivision]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIOClientDivision]
	

CREATE TABLE [dbo].[DataIOClientDivision](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapErrorCode]					int NULL,	
	[mapActionCode]					varchar(10) NULL,
	[mapRecordType]					varchar(10) NULL,
	[ClientGroupID]					varchar(50) NULL,
	[ClientKey] 					varchar(50) NULL,
	[TestFlag]						int NULL DEFAULT (0),

	[DivisionID]					varchar(50) NULL,
	[DivisionName]					varchar(50) NULL,
	[DivisionShortName]				varchar(50) NULL,
	[DivisionCode]					varchar(50) NULL,
	[DivisionSubCode1]				varchar(50) NULL,
	[DivisionSubCode2]				varchar(50) NULL,
	[DivisionSubCode3]				varchar(50) NULL,
	[InactiveYN]					int NULL,
	CONSTRAINT [PK_DataIOClientDivision] PRIMARY KEY NONCLUSTERED 
		(
			[mapRecordID] ASC
	    )   ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_DataIOClientDivision ON DataIOClientDivision (mapJobID, mapDirectionFlag, mapClientID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOClientDivision]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOClientDivision]
	

CREATE TABLE [dbo].[ArchiveDataIOClientDivision](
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
	[TestFlag]						int NULL,
	
	[DivisionID]					varchar(50) NULL,
	[DivisionName]					varchar(50) NULL,
	[DivisionShortName]				varchar(50) NULL,
	[DivisionCode]					varchar(50) NULL,
	[DivisionSubCode1]				varchar(50) NULL,
	[DivisionSubCode2]				varchar(50) NULL,
	[DivisionSubCode3]				varchar(50) NULL,
	[InactiveYN]					int NULL
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOClientDivision ON ArchiveDataIOClientDivision (mapJobID, mapDirectionFlag, mapClientID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOClientDivisionHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOClientDivisionHistory]
	

CREATE TABLE [dbo].[ArchiveDataIOClientDivisionHistory](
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
	[TestFlag]						int NULL,
	
	[DivisionID]					varchar(50) NULL,
	[DivisionName]					varchar(50) NULL,
	[DivisionShortName]				varchar(50) NULL,
	[DivisionCode]					varchar(50) NULL,
	[DivisionSubCode1]				varchar(50) NULL,
	[DivisionSubCode2]				varchar(50) NULL,
	[DivisionSubCode3]				varchar(50) NULL,
	[InactiveYN]					int NULL,
	CONSTRAINT [PK_ArchiveDataIOClientDivisionHistory] PRIMARY KEY NONCLUSTERED 
		(
			[mapRecordID] ASC
	    )   ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOClientDivisionHistory ON ArchiveDataIOClientDivisionHistory (mapJobID, mapDirectionFlag, mapClientID)




/****************************
	DataIOClientLocation
****************************/

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIOClientLocation]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIOClientLocation]
	

CREATE TABLE [dbo].[DataIOClientLocation](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapErrorCode]					int NULL,	
	[mapActionCode]					varchar(10) NULL,
	[mapRecordType]					varchar(10) NULL,
	[ClientGroupID]					varchar(50) NULL,
	[ClientKey] 					varchar(50) NULL,
	[TestFlag]						int NULL DEFAULT (0),
	
	[LocationID]					varchar(50) NULL,
	[LocationName]					varchar(50) NULL,
	[LocationShortName]				varchar(50) NULL,
	[LocationCode]					varchar(50) NULL,
	[LocationSubCode1]				varchar(50) NULL,
	[LocationSubCode2]				varchar(50) NULL,
	[LocationSubCode3]				varchar(50) NULL,
	[LocationSubCode4]				varchar(50) NULL,
	[LocationSubCode5]				varchar(50) NULL,
	[LocationSubCode6]				varchar(50) NULL,
	[InactiveYN]					int NULL,
	CONSTRAINT [PK_DataIOClientLocation] PRIMARY KEY NONCLUSTERED 
		(
			[mapRecordID] ASC
	    )   ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_DataIOClientLocation ON DataIOClientLocation (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOClientLocation]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOClientLocation]
	

CREATE TABLE [dbo].[ArchiveDataIOClientLocation](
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
	[TestFlag]						int NULL,
	
	[LocationID]					varchar(50) NULL,
	[LocationName]					varchar(50) NULL,
	[LocationShortName]				varchar(50) NULL,
	[LocationCode]					varchar(50) NULL,
	[LocationSubCode1]				varchar(50) NULL,
	[LocationSubCode2]				varchar(50) NULL,
	[LocationSubCode3]				varchar(50) NULL,
	[LocationSubCode4]				varchar(50) NULL,
	[LocationSubCode5]				varchar(50) NULL,
	[LocationSubCode6]				varchar(50) NULL,
	[InactiveYN]					int NULL
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOClientLocation ON ArchiveDataIOClientLocation (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOClientLocationHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOClientLocationHistory]
	

CREATE TABLE [dbo].[ArchiveDataIOClientLocationHistory](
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
	[TestFlag]						int NULL,
	
	[LocationID]					varchar(50) NULL,
	[LocationName]					varchar(50) NULL,
	[LocationShortName]				varchar(50) NULL,
	[LocationCode]					varchar(50) NULL,
	[LocationSubCode1]				varchar(50) NULL,
	[LocationSubCode2]				varchar(50) NULL,
	[LocationSubCode3]				varchar(50) NULL,
	[LocationSubCode4]				varchar(50) NULL,
	[LocationSubCode5]				varchar(50) NULL,
	[LocationSubCode6]				varchar(50) NULL,
	[InactiveYN]					int NULL,
	CONSTRAINT [PK_ArchiveDataIOClientLocationHistory] PRIMARY KEY NONCLUSTERED 
		(
			[mapRecordID] ASC
	    )   ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOClientLocationHistory ON ArchiveDataIOClientLocationHistory (mapJobID, mapDirectionFlag, mapClientID)




/****************************
	DataIOClientDepartment
****************************/

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIOClientDepartment]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIOClientDepartment]
	

CREATE TABLE [dbo].[DataIOClientDepartment](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapErrorCode]					int NULL,	
	[mapActionCode]					varchar(10) NULL,
	[mapRecordType]					varchar(10) NULL,
	[ClientGroupID]					varchar(50) NULL,
	[ClientKey] 					varchar(50) NULL,
	[TestFlag]						int NULL DEFAULT (0),
	
	[DepartmentID]					varchar(50) NULL,
	[DepartmentName]				varchar(50) NULL,
	[DepartmentShortName]			varchar(50) NULL,
	[DepartmentCode]				varchar(50) NULL,
	[DepartmentSubCode1]			varchar(50) NULL,
	[DepartmentSubCode2]			varchar(50) NULL,
	[DepartmentSubCode3]			varchar(50) NULL,
	[InactiveYN]					int NULL,
	CONSTRAINT [PK_DataIOClientDepartment] PRIMARY KEY NONCLUSTERED 
		(
			[mapRecordID] ASC
	    )   ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_DataIOClientDepartment ON DataIOClientDepartment (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOClientDepartment]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOClientDepartment]
	

CREATE TABLE [dbo].[ArchiveDataIOClientDepartment](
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
	[TestFlag]						int NULL,
	
	[DepartmentID]					varchar(50) NULL,
	[DepartmentName]				varchar(50) NULL,
	[DepartmentShortName]			varchar(50) NULL,
	[DepartmentCode]				varchar(50) NULL,
	[DepartmentSubCode1]			varchar(50) NULL,
	[DepartmentSubCode2]			varchar(50) NULL,
	[DepartmentSubCode3]			varchar(50) NULL,
	[InactiveYN]					int NULL
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOClientDepartment ON ArchiveDataIOClientDepartment (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOClientDepartmentHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOClientDepartmentHistory]
	

CREATE TABLE [dbo].[ArchiveDataIOClientDepartmentHistory](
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
	[TestFlag]						int NULL,
	
	[DepartmentID]					varchar(50) NULL,
	[DepartmentName]				varchar(50) NULL,
	[DepartmentShortName]			varchar(50) NULL,
	[DepartmentCode]				varchar(50) NULL,
	[DepartmentSubCode1]			varchar(50) NULL,
	[DepartmentSubCode2]			varchar(50) NULL,
	[DepartmentSubCode3]			varchar(50) NULL,
	[InactiveYN]					int NULL,
	CONSTRAINT [PK_ArchiveDataIOClientDepartmentHistory] PRIMARY KEY NONCLUSTERED 
		(
			[mapRecordID] ASC
	    )   ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOClientDepartmentHistory ON ArchiveDataIOClientDepartmentHistory (mapJobID, mapDirectionFlag, mapClientID)




/****************************
	DataIOClientBenefitClass
****************************/

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIOClientBenefitClass]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIOClientBenefitClass]
	

CREATE TABLE [dbo].[DataIOClientBenefitClass](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapErrorCode]					int NULL,	
	[mapActionCode]					varchar(10) NULL,
	[mapRecordType]					varchar(10) NULL,
	[ClientGroupID]					varchar(50) NULL,
	[ClientKey] 					varchar(50) NULL,
	[TestFlag]						int NULL DEFAULT (0),
	
	[BenefitClassID]				varchar(50) NULL,
	[BenefitClassName]				varchar(50) NULL,
	[BenefitClassDescription]		varchar(100) NULL,
	[BenefitEligibleYN]				int NULL,
	[ImportCode]					varchar(50) NULL,
	CONSTRAINT [PK_DataIOClientBenefitClass] PRIMARY KEY NONCLUSTERED 
		(
			[mapRecordID] ASC
	    )   ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_DataIOClientBenefitClass ON DataIOClientBenefitClass (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOClientBenefitClass]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOClientBenefitClass]
	

CREATE TABLE [dbo].[ArchiveDataIOClientBenefitClass](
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
	[TestFlag]						int NULL,
	
	[BenefitClassID]				varchar(50) NULL,
	[BenefitClassName]				varchar(50) NULL,
	[BenefitClassDescription]		varchar(100) NULL,
	[BenefitEligibleYN]				int NULL,
	[ImportCode]					varchar(50) NULL
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOClientBenefitClass ON ArchiveDataIOClientBenefitClass (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOClientBenefitClassHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOClientBenefitClassHistory]
	

CREATE TABLE [dbo].[ArchiveDataIOClientBenefitClassHistory](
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
	[TestFlag]						int NULL,
	
	[BenefitClassID]				varchar(50) NULL,
	[BenefitClassName]				varchar(50) NULL,
	[BenefitClassDescription]		varchar(100) NULL,
	[BenefitEligibleYN]				int NULL,
	[ImportCode]					varchar(50) NULL,
	CONSTRAINT [PK_ArchiveDataIOClientBenefitClassHistory] PRIMARY KEY NONCLUSTERED 
		(
			[mapRecordID] ASC
	    )   ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOClientBenefitClassHistory ON ArchiveDataIOClientBenefitClassHistory (mapJobID, mapDirectionFlag, mapClientID)




/****************************
	DataIOClientBenefitPlan
****************************/

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIOClientBenefitPlan]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIOClientBenefitPlan]
	

CREATE TABLE [dbo].[DataIOClientBenefitPlan](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapErrorCode]					int NULL,	
	[mapActionCode]					varchar(10) NULL,
	[mapRecordType]					varchar(10) NULL,
	[ClientGroupID]					varchar(50) NULL,
	[ClientKey] 					varchar(50) NULL,
	[TestFlag]						int NULL DEFAULT (0),
	
	[PlanID]						varchar(50) NULL,
	[BenefitPlanTypeID]				varchar(50) NULL,
	[PlanName]						varchar(150) NULL,
	[PlanAbbreviation]				varchar(50) NULL,
	[InternalName]					varchar(50) NULL,
	[PlanNumber]					varchar(50) NULL,
	[COBRANumber]					varchar(50) NULL,
	[RxNumber]						varchar(50) NULL,
	[VendorID]						varchar(50) NULL,
	[Group]							varchar(50) NULL,
	[Group2]						varchar(50) NULL,
	[Group3]						varchar(50) NULL,
	[Group4]						varchar(50) NULL,
	[Group5]						varchar(50) NULL,
	[DeductionCode]					varchar(50) NULL,
	[DeductionCode2]				varchar(50) NULL,
	[DeductionCode3]				varchar(50) NULL,
	[Branch]						varchar(50) NULL,
	[Branch2]						varchar(50) NULL,
	[Branch3]						varchar(50) NULL,
	[Branch4]						varchar(50) NULL,
	[Branch5]						varchar(50) NULL,
	[OtherBenefit]					varchar(50) NULL,
	[EnrollmentTypeLV]				int NULL,
	[CoordinateBenefitsYN]			int NULL,
	[WaivePlan]						int NULL,
	[ImportCode]					varchar(50) NULL,
	CONSTRAINT [PK_DataIOClientBenefitPlan] PRIMARY KEY NONCLUSTERED 
		(
			[mapRecordID] ASC
	    )   ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_DataIOClientBenefitPlan ON DataIOClientBenefitPlan (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOClientBenefitPlan]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOClientBenefitPlan]
	

CREATE TABLE [dbo].[ArchiveDataIOClientBenefitPlan](
	[mapRecordID]					bigint NOT NULL,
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
	[TestFlag]						int NULL,
	
	[PlanID]						varchar(50) NULL,
	[BenefitPlanTypeID]				varchar(50) NULL,
	[PlanName]						varchar(50) NULL,
	[PlanAbbreviation]				varchar(50) NULL,
	[InternalName]					varchar(50) NULL,
	[PlanNumber]					varchar(50) NULL,
	[COBRANumber]					varchar(50) NULL,
	[RxNumber]						varchar(50) NULL,
	[VendorID]						varchar(50) NULL,
	[Group]							varchar(50) NULL,
	[Group2]						varchar(50) NULL,
	[Group3]						varchar(50) NULL,
	[Group4]						varchar(50) NULL,
	[Group5]						varchar(50) NULL,
	[DeductionCode]					varchar(50) NULL,
	[DeductionCode2]				varchar(50) NULL,
	[DeductionCode3]				varchar(50) NULL,
	[Branch]						varchar(50) NULL,
	[Branch2]						varchar(50) NULL,
	[Branch3]						varchar(50) NULL,
	[Branch4]						varchar(50) NULL,
	[Branch5]						varchar(50) NULL,
	[OtherBenefit]					varchar(50) NULL,
	[EnrollmentTypeLV]				int NULL,
	[CoordinateBenefitsYN]			int NULL,
	[WaivePlan]						int NULL,
	[ImportCode]					varchar(50) NULL
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOClientBenefitPlan ON ArchiveDataIOClientBenefitPlan (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOClientBenefitPlanHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOClientBenefitPlanHistory]
	

CREATE TABLE [dbo].[ArchiveDataIOClientBenefitPlanHistory](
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
	[TestFlag]						int NULL,
	
	[PlanID]						varchar(50) NULL,
	[BenefitPlanTypeID]				varchar(50) NULL,
	[PlanName]						varchar(50) NULL,
	[PlanAbbreviation]				varchar(50) NULL,
	[InternalName]					varchar(50) NULL,
	[PlanNumber]					varchar(50) NULL,
	[COBRANumber]					varchar(50) NULL,
	[RxNumber]						varchar(50) NULL,
	[VendorID]						varchar(50) NULL,
	[Group]							varchar(50) NULL,
	[Group2]						varchar(50) NULL,
	[Group3]						varchar(50) NULL,
	[Group4]						varchar(50) NULL,
	[Group5]						varchar(50) NULL,
	[DeductionCode]					varchar(50) NULL,
	[DeductionCode2]				varchar(50) NULL,
	[DeductionCode3]				varchar(50) NULL,
	[Branch]						varchar(50) NULL,
	[Branch2]						varchar(50) NULL,
	[Branch3]						varchar(50) NULL,
	[Branch4]						varchar(50) NULL,
	[Branch5]						varchar(50) NULL,
	[OtherBenefit]					varchar(50) NULL,
	[EnrollmentTypeLV]				int NULL,
	[CoordinateBenefitsYN]			int NULL,
	[WaivePlan]						int NULL,
	[ImportCode]					varchar(50) NULL,
	CONSTRAINT [PK_ArchiveDataIOClientBenefitPlanHistory] PRIMARY KEY NONCLUSTERED 
		(
			[mapRecordID] ASC
	    )   ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOClientBenefitPlanHistory ON ArchiveDataIOClientBenefitPlanHistory (mapJobID, mapDirectionFlag, mapClientID)




/****************************
	DataIOClientBusinessUnit
****************************/

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIOClientBusinessUnit]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIOClientBusinessUnit]
	

CREATE TABLE [dbo].[DataIOClientBusinessUnit](
	[mapRecordID]							bigint IDENTITY(1,1) NOT NULL,
	[mapDataChangeDate]						[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]								int NOT NULL,
	[mapJobRunLogID]						int NOT NULL,
	[mapDirectionFlag]						int NOT NULL DEFAULT (1),
	[mapSystemID]							int NOT NULL,
	[mapClientID]							int NOT NULL,
	[mapErrorCode]							int NULL,
	[mapActionCode]							varchar(10) NULL,
	[mapRecordType]							varchar(10) NULL,	
	[ClientGroupID]							varchar(50) NULL,
	[ClientKey] 							varchar(50) NULL,
	[TestFlag]								int NULL DEFAULT (0),
	
	[BusinessUnitID]						varchar(50) NULL,
	[BusinessUnitName]						varchar(50) NULL,
	[BusinessUnitShortName]					varchar(50) NULL,
	[BusinessUnitCode]						varchar(50) NULL,
	[BusinessUnitSubCode1]					varchar(50) NULL,
	[BusinessUnitSubCode2]					varchar(50) NULL,
	[BusinessUnitSubCode3]					varchar(50) NULL,
	[BusinessUnitSubCode4]					varchar(50) NULL,
	[BusinessUnitSubCode5] 					varchar(50) NULL,
	[BusinessUnitSubCode6]					varchar(50) NULL,
	[InactiveYN]							varchar(50) NULL,
	CONSTRAINT [PK_DataIOClientBusinessUnit] PRIMARY KEY NONCLUSTERED 
		(
			[mapRecordID] ASC
	    )   ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_DataIOClientBusinessUnit ON DataIOClientBusinessUnit (mapJobID, mapDirectionFlag, mapClientID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOClientBusinessUnit]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOClientBusinessUnit]
	

CREATE TABLE [dbo].[ArchiveDataIOClientBusinessUnit](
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
	[ClientGroupID]							varchar(50) NULL,
	[ClientKey] 							varchar(50) NULL,
	[TestFlag]								int NULL DEFAULT (0),
	
	[BusinessUnitID]						varchar(50) NULL,
	[BusinessUnitName]						varchar(50) NULL,
	[BusinessUnitShortName]					varchar(50) NULL,
	[BusinessUnitCode]						varchar(50) NULL,
	[BusinessUnitSubCode1]					varchar(50) NULL,
	[BusinessUnitSubCode2]					varchar(50) NULL,
	[BusinessUnitSubCode3]					varchar(50) NULL,
	[BusinessUnitSubCode4]					varchar(50) NULL,
	[BusinessUnitSubCode5] 					varchar(50) NULL,
	[BusinessUnitSubCode6]					varchar(50) NULL,
	[InactiveYN]							varchar(50) NULL
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOClientBusinessUnit ON ArchiveDataIOClientBusinessUnit (mapJobID, mapDirectionFlag, mapClientID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOClientBusinessUnitHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOClientBusinessUnitHistory]
	

CREATE TABLE [dbo].[ArchiveDataIOClientBusinessUnitHistory](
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
	[ClientGroupID]							varchar(50) NULL,
	[ClientKey] 							varchar(50) NULL,
	[TestFlag]								int NULL DEFAULT (0),
	
	[BusinessUnitID]						varchar(50) NULL,
	[BusinessUnitName]						varchar(50) NULL,
	[BusinessUnitShortName]					varchar(50) NULL,
	[BusinessUnitCode]						varchar(50) NULL,
	[BusinessUnitSubCode1]					varchar(50) NULL,
	[BusinessUnitSubCode2]					varchar(50) NULL,
	[BusinessUnitSubCode3]					varchar(50) NULL,
	[BusinessUnitSubCode4]					varchar(50) NULL,
	[BusinessUnitSubCode5] 					varchar(50) NULL,
	[BusinessUnitSubCode6]					varchar(50) NULL,
	[InactiveYN]							varchar(50) NULL,
	CONSTRAINT [PK_ArchiveDataIOClientBusinessUnitHistory] PRIMARY KEY NONCLUSTERED 
		(
			[mapRecordID] ASC
	    )   ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOClientBusinessUnitHistory ON ArchiveDataIOClientBusinessUnitHistory (mapJobID, mapDirectionFlag, mapClientID)




/****************************
	DataIOClientRegion
****************************/

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIOClientRegion]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIOClientRegion]
	

CREATE TABLE [dbo].[DataIOClientRegion](
	[mapRecordID]							bigint IDENTITY(1,1) NOT NULL,
	[mapDataChangeDate]						[dbo].[RecordChangeDate] NOT NULL,
	[mapJobID]								int NOT NULL,
	[mapJobRunLogID]						int NOT NULL,
	[mapDirectionFlag]						int NOT NULL DEFAULT (1),
	[mapSystemID]							int NOT NULL,
	[mapClientID]							int NOT NULL,
	[mapErrorCode]							int NULL,	
	[mapActionCode]							varchar(10) NULL,
	[mapRecordType]							varchar(10) NULL,
	[ClientGroupID]							varchar(50) NULL,
	[ClientKey] 							varchar(50) NULL,
	[TestFlag]								int NULL DEFAULT (0),
	
	[RegionID] 								varchar(50) NULL,
	[RegionName] 							varchar(50) NULL,
	[RegionShortName] 						varchar(50) NULL,
	[RegionCode] 							varchar(50) NULL,
	[RegionSubCode1]						varchar(50) NULL,
	[RegionSubCode2]						varchar(50) NULL,
	[RegionSubCode3]						varchar(50) NULL,
	[InactiveYN]							varchar(50) NULL,
	CONSTRAINT [PK_DataIOClientRegion] PRIMARY KEY NONCLUSTERED 
		(
			[mapRecordID] ASC
	    )   ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_DataIOClientRegion ON DataIOClientRegion (mapJobID, mapDirectionFlag, mapClientID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOClientRegion]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOClientRegion]
	

CREATE TABLE [dbo].[ArchiveDataIOClientRegion](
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
	[ClientGroupID]							varchar(50) NULL,
	[ClientKey] 							varchar(50) NULL,
	[TestFlag]								int NULL DEFAULT (0),
	
	[RegionID] 								varchar(50) NULL,
	[RegionName] 							varchar(50) NULL,
	[RegionShortName] 						varchar(50) NULL,
	[RegionCode] 							varchar(50) NULL,
	[RegionSubCode1]						varchar(50) NULL,
	[RegionSubCode2]						varchar(50) NULL,
	[RegionSubCode3]						varchar(50) NULL,
	[InactiveYN]							varchar(50) NULL
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOClientRegion ON ArchiveDataIOClientRegion (mapJobID, mapDirectionFlag, mapClientID)



IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIOClientRegionHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIOClientRegionHistory]
	

CREATE TABLE [dbo].[ArchiveDataIOClientRegionHistory](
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
	[ClientGroupID]							varchar(50) NULL,
	[ClientKey] 							varchar(50) NULL,
	[TestFlag]								int NULL DEFAULT (0),
	
	[RegionID] 								varchar(50) NULL,
	[RegionName] 							varchar(50) NULL,
	[RegionShortName] 						varchar(50) NULL,
	[RegionCode] 							varchar(50) NULL,
	[RegionSubCode1]						varchar(50) NULL,
	[RegionSubCode2]						varchar(50) NULL,
	[RegionSubCode3]						varchar(50) NULL,
	[InactiveYN]							varchar(50) NULL,
	CONSTRAINT [PK_ArchiveDataIOClientRegionHistory] PRIMARY KEY NONCLUSTERED 
		(
			[mapRecordID] ASC
	    )   ON [PRIMARY]
)

CREATE CLUSTERED INDEX IX_ArchiveDataIOClientRegionHistory ON ArchiveDataIOClientRegionHistory (mapJobID, mapDirectionFlag, mapClientID)