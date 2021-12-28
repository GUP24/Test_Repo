/*
DataOut834AK1
DataOut834AK2
DataOut834AK3
DataOut834AK4
DataOut834AK5
DataOut834AK9
DataOut834TA1
*/

-- *** DataIO834ACT *** --

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIO834ACT]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIO834ACT]	

CREATE TABLE [dbo].[DataIO834ACT](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	--[mapArchiveBeginDate]			datetime NULL,
	--[mapArchiveEndDate]			datetime NULL,
	--[mapArchiveBeginLogID]		int NULL,
	--[mapArchiveEndLogID]			int NULL,
	--[mapArchiveDeleteLogID]		int NULL,
	--[mapArchiveIsCurrentFlag]		bit NOT NULL DEFAULT (0),
	--[mapArchiveIsDeletedFlag]		bit NOT NULL DEFAULT (0),
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint IDENTITY(1,1) NOT NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[ACT01_Account_Number]			[varchar](75) NULL,
	[ACT02_Name]					[varchar](60) NULL,
	[ACT03_ID_Code_Qualifier]		[varchar](2) NULL,
	[ACT04_ID_Code]					[varchar](80) NULL,
	[ACT05_Acct_Number_Qualifier]	[varchar](30) NULL,
	[ACT06_Account_Number]			[varchar](75) NULL,
	[ACT07_Description]				[varchar](80) NULL,
	[ACT08_Payment_Method_Code]		[varchar](10) NULL,
	[ACT09_Benefit_Status_Code]		[varchar](15) NULL
	
	CONSTRAINT [PK_DataIO834ACT] PRIMARY KEY NONCLUSTERED
)
CREATE CLUSTERED INDEX IX_DataIO834ACT ON DataIO834ACT (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834ACT]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834ACT]	

CREATE TABLE [dbo].[ArchiveDataIO834ACT](
	[mapRecordID]					bigint NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[ACT01_Account_Number]			[varchar](75) NULL,
	[ACT02_Name]					[varchar](60) NULL,
	[ACT03_ID_Code_Qualifier]		[varchar](2) NULL,
	[ACT04_ID_Code]					[varchar](80) NULL,
	[ACT05_Acct_Number_Qualifier]	[varchar](30) NULL,
	[ACT06_Account_Number]			[varchar](75) NULL,
	[ACT07_Description]				[varchar](80) NULL,
	[ACT08_Payment_Method_Code]		[varchar](10) NULL,
	[ACT09_Benefit_Status_Code]		[varchar](15) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834ACT ON ArchiveDataIO834ACT (mapJobID, mapDirectionFlag, mapClientID)

[mapArchiveIsCurrent] ASC,
	[mapJobID] ASC,
	[mapDirectionFlag] ASC
IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834ACTHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834ACTHistory]

CREATE TABLE [dbo].[ArchiveDataIO834ACTHistory](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[ACT01_Account_Number]			[varchar](75) NULL,
	[ACT02_Name]					[varchar](60) NULL,
	[ACT03_ID_Code_Qualifier]		[varchar](2) NULL,
	[ACT04_ID_Code]					[varchar](80) NULL,
	[ACT05_Acct_Number_Qualifier]	[varchar](30) NULL,
	[ACT06_Account_Number]			[varchar](75) NULL,
	[ACT07_Description]				[varchar](80) NULL,
	[ACT08_Payment_Method_Code]		[varchar](10) NULL,
	[ACT09_Benefit_Status_Code]		[varchar](15) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834ACTHistory ON ArchiveDataIO834ACTHistory ([mapArchiveIsCurrent] ASC,	[mapJobID] ASC,	[mapDirectionFlag] ASC)



-- *** DataIO834AMT *** --

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIO834AMT]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIO834AMT]	

CREATE TABLE [dbo].[DataIO834AMT](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	--[mapArchiveBeginDate]			datetime NULL,
	--[mapArchiveEndDate]			datetime NULL,
	--[mapArchiveBeginLogID]		int NULL,
	--[mapArchiveEndLogID]			int NULL,
	--[mapArchiveDeleteLogID]		int NULL,
	--[mapArchiveIsCurrentFlag]		bit NOT NULL DEFAULT (0),
	--[mapArchiveIsDeletedFlag]		bit NOT NULL DEFAULT (0),
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint IDENTITY(1,1) NOT NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[AMT01_Amount_Qual_Code]		[varchar](15) NULL,
	[AMT02_Monetary_Amount]			[varchar](30) NULL,
	[AMT03_Cred_Debit_Flag_Code]	[varchar](15) NULL
)
CREATE CLUSTERED INDEX IX_DataIO834AMT ON DataIO834AMT (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834AMT]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834AMT]	

CREATE TABLE [dbo].[ArchiveDataIO834AMT](
	[mapRecordID]					bigint NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[AMT01_Amount_Qual_Code]		[varchar](15) NULL,
	[AMT02_Monetary_Amount]			[varchar](30) NULL,
	[AMT03_Cred_Debit_Flag_Code]	[varchar](15) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834AMT ON ArchiveDataIO834AMT (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834AMTHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834AMTHistory]

CREATE TABLE [dbo].[ArchiveDataIO834AMTHistory](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[AMT01_Amount_Qual_Code]		[varchar](15) NULL,
	[AMT02_Monetary_Amount]			[varchar](30) NULL,
	[AMT03_Cred_Debit_Flag_Code]	[varchar](15) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834AMTHistory ON ArchiveDataIO834AMTHistory ([mapArchiveIsCurrent] ASC,	[mapJobID] ASC,	[mapDirectionFlag] ASC)



-- *** DataIO834BGN *** --

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIO834BGN]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIO834BGN]	

CREATE TABLE [dbo].[DataIO834BGN](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	--[mapArchiveBeginDate]			datetime NULL,
	--[mapArchiveEndDate]			datetime NULL,
	--[mapArchiveBeginLogID]		int NULL,
	--[mapArchiveEndLogID]			int NULL,
	--[mapArchiveDeleteLogID]		int NULL,
	--[mapArchiveIsCurrentFlag]		bit NOT NULL DEFAULT (0),
	--[mapArchiveIsDeletedFlag]		bit NOT NULL DEFAULT (0),
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint IDENTITY(1,1) NOT NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[BGN01_TS_Purpose_Code]			[varchar](30) NULL,
	[BGN02_Reference_Ident]			[varchar](75) NULL,
	[BGN03_Date]					[varchar](30) NULL,
	[BGN04_Time]					[varchar](30) NULL,
	[BGN05_Time_Code]				[varchar](50) NULL,
	[BGN06_Reference_Ident]			[varchar](100) NULL,
	[BGN07_Transaction_Type_Code]	[varchar](2) NULL,
	[BGN08_Action_Code]				[varchar](30) NULL,
	[BGN09_Security_Level_Code]		[varchar](2) NULL
)
CREATE CLUSTERED INDEX IX_DataIO834BGN ON DataIO834BGN (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834BGN]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834BGN]	

CREATE TABLE [dbo].[ArchiveDataIO834BGN](
	[mapRecordID]					bigint NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[BGN01_TS_Purpose_Code]			[varchar](30) NULL,
	[BGN02_Reference_Ident]			[varchar](75) NULL,
	[BGN03_Date]					[varchar](30) NULL,
	[BGN04_Time]					[varchar](30) NULL,
	[BGN05_Time_Code]				[varchar](50) NULL,
	[BGN06_Reference_Ident]			[varchar](100) NULL,
	[BGN07_Transaction_Type_Code]	[varchar](2) NULL,
	[BGN08_Action_Code]				[varchar](30) NULL,
	[BGN09_Security_Level_Code]		[varchar](2) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834BGN ON ArchiveDataIO834BGN (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834BGNHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834BGNHistory]

CREATE TABLE [dbo].[ArchiveDataIO834BGNHistory](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
		[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[BGN01_TS_Purpose_Code]			[varchar](30) NULL,
	[BGN02_Reference_Ident]			[varchar](75) NULL,
	[BGN03_Date]					[varchar](30) NULL,
	[BGN04_Time]					[varchar](30) NULL,
	[BGN05_Time_Code]				[varchar](50) NULL,
	[BGN06_Reference_Ident]			[varchar](100) NULL,
	[BGN07_Transaction_Type_Code]	[varchar](2) NULL,
	[BGN08_Action_Code]				[varchar](30) NULL,
	[BGN09_Security_Level_Code]		[varchar](2) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834BGNHistory ON ArchiveDataIO834BGNHistory ([mapArchiveIsCurrent] ASC,	[mapJobID] ASC,	[mapDirectionFlag] ASC)



-- *** DataIO834COB *** --

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIO834COB]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIO834COB]	

CREATE TABLE [dbo].[DataIO834COB](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	--[mapArchiveBeginDate]			datetime NULL,
	--[mapArchiveEndDate]			datetime NULL,
	--[mapArchiveBeginLogID]		int NULL,
	--[mapArchiveEndLogID]			int NULL,
	--[mapArchiveDeleteLogID]		int NULL,
	--[mapArchiveIsCurrentFlag]		bit NOT NULL DEFAULT (0),
	--[mapArchiveIsDeletedFlag]		bit NOT NULL DEFAULT (0),
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint IDENTITY(1,1) NOT NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[COB01_Payer_Resp_Seq_No_Code]	[varchar](30) NULL,
	[COB02_Reference_Ident]			[varchar](50) NULL,
	[COB03_Benefits_Coord_Code]		[varchar](15) NULL
)
CREATE CLUSTERED INDEX IX_DataIO834COB ON DataIO834COB (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834COB]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834COB]	

CREATE TABLE [dbo].[ArchiveDataIO834COB](
	[mapRecordID]					bigint NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[COB01_Payer_Resp_Seq_No_Code]	[varchar](30) NULL,
	[COB02_Reference_Ident]			[varchar](50) NULL,
	[COB03_Benefits_Coord_Code]		[varchar](15) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834COB ON ArchiveDataIO834COB (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834COBHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834COBHistory]

CREATE TABLE [dbo].[ArchiveDataIO834COBHistory](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[COB01_Payer_Resp_Seq_No_Code]	[varchar](30) NULL,
	[COB02_Reference_Ident]			[varchar](50) NULL,
	[COB03_Benefits_Coord_Code]		[varchar](15) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834COBHistory ON ArchiveDataIO834COBHistory ([mapArchiveIsCurrent] ASC,	[mapJobID] ASC,	[mapDirectionFlag] ASC)



-- *** DataIO834DMG *** --

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIO834DMG]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIO834DMG]	

CREATE TABLE [dbo].[DataIO834DMG](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	--[mapArchiveBeginDate]			datetime NULL,
	--[mapArchiveEndDate]			datetime NULL,
	--[mapArchiveBeginLogID]		int NULL,
	--[mapArchiveEndLogID]			int NULL,
	--[mapArchiveDeleteLogID]		int NULL,
	--[mapArchiveIsCurrentFlag]		bit NOT NULL DEFAULT (0),
	--[mapArchiveIsDeletedFlag]		bit NOT NULL DEFAULT (0),
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint IDENTITY(1,1) NOT NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[DMG01_Date_Time_Format_Qual]	[varchar](15) NULL,
	[DMG02_Date_Time_Period]		[varchar](75) NULL,
	[DMG03_Gender_Code]				[varchar](15) NULL,
	[DMG04_Marital_Status_Code]		[varchar](15) NULL,
	[DMG05_Race_Or_Ethnic_Code]		[varchar](50) NULL,
	[DMG06_Citizenship_Status_Code] [varchar](15) NULL,
	[DMG07_Country_Code]			[varchar](50) NULL,
	[DMG08_Basis_Of_Verif_Code]		[varchar](15) NULL,
	[DMG09_Quantity]				[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_DataIO834DMG ON DataIO834DMG (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834DMG]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834DMG]	

CREATE TABLE [dbo].[ArchiveDataIO834DMG](
	[mapRecordID]					bigint NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[DMG01_Date_Time_Format_Qual]	[varchar](15) NULL,
	[DMG02_Date_Time_Period]		[varchar](75) NULL,
	[DMG03_Gender_Code]				[varchar](15) NULL,
	[DMG04_Marital_Status_Code]		[varchar](15) NULL,
	[DMG05_Race_Or_Ethnic_Code]		[varchar](50) NULL,
	[DMG06_Citizenship_Status_Code] [varchar](15) NULL,
	[DMG07_Country_Code]			[varchar](50) NULL,
	[DMG08_Basis_Of_Verif_Code]		[varchar](15) NULL,
	[DMG09_Quantity]				[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834DMG ON ArchiveDataIO834DMG (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834DMGHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834DMGHistory]

CREATE TABLE [dbo].[ArchiveDataIO834DMGHistory](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
		[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[DMG01_Date_Time_Format_Qual]	[varchar](15) NULL,
	[DMG02_Date_Time_Period]		[varchar](75) NULL,
	[DMG03_Gender_Code]				[varchar](15) NULL,
	[DMG04_Marital_Status_Code]		[varchar](15) NULL,
	[DMG05_Race_Or_Ethnic_Code]		[varchar](50) NULL,
	[DMG06_Citizenship_Status_Code] [varchar](15) NULL,
	[DMG07_Country_Code]			[varchar](50) NULL,
	[DMG08_Basis_Of_Verif_Code]		[varchar](15) NULL,
	[DMG09_Quantity]				[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834DMGHistory ON ArchiveDataIO834DMGHistory ([mapArchiveIsCurrent] ASC,	[mapJobID] ASC,	[mapDirectionFlag] ASC)



-- *** DataIO834DSB *** --

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIO834DSB]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIO834DSB]	

CREATE TABLE [dbo].[DataIO834DSB](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	--[mapArchiveBeginDate]			datetime NULL,
	--[mapArchiveEndDate]			datetime NULL,
	--[mapArchiveBeginLogID]		int NULL,
	--[mapArchiveEndLogID]			int NULL,
	--[mapArchiveDeleteLogID]		int NULL,
	--[mapArchiveIsCurrentFlag]		bit NOT NULL DEFAULT (0),
	--[mapArchiveIsDeletedFlag]		bit NOT NULL DEFAULT (0),
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint IDENTITY(1,1) NOT NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[DSB01_Disability_Type_Code]	[varchar](15) NULL,
	[DSB02_Quantity]				[varchar](30) NULL,
	[DSB03_Occupation_Code]			[varchar](15) NULL,
	[DSB04_Work_Inty_Code]			[varchar](15) NULL,
	[DSB05_Product_Option_Code]		[varchar](30) NULL,
	[DSB06_Monetary_Amount]			[varchar](30) NULL,
	[DSB07_Prod_Serv_ID_Qual]		[varchar](30) NULL,
	[DSB08_Medical_Code_Value]		[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_DataIO834DSB ON DataIO834DSB (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834DSB]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834DSB]	

CREATE TABLE [dbo].[ArchiveDataIO834DSB](
	[mapRecordID]					bigint NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[DSB01_Disability_Type_Code]	[varchar](15) NULL,
	[DSB02_Quantity]				[varchar](30) NULL,
	[DSB03_Occupation_Code]			[varchar](15) NULL,
	[DSB04_Work_Inty_Code]			[varchar](15) NULL,
	[DSB05_Product_Option_Code]		[varchar](30) NULL,
	[DSB06_Monetary_Amount]			[varchar](30) NULL,
	[DSB07_Prod_Serv_ID_Qual]		[varchar](30) NULL,
	[DSB08_Medical_Code_Value]		[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834DSB ON ArchiveDataIO834DSB (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834DSBHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834DSBHistory]

CREATE TABLE [dbo].[ArchiveDataIO834DSBHistory](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[DSB01_Disability_Type_Code]	[varchar](15) NULL,
	[DSB02_Quantity]				[varchar](30) NULL,
	[DSB03_Occupation_Code]			[varchar](15) NULL,
	[DSB04_Work_Inty_Code]			[varchar](15) NULL,
	[DSB05_Product_Option_Code]		[varchar](30) NULL,
	[DSB06_Monetary_Amount]			[varchar](30) NULL,
	[DSB07_Prod_Serv_ID_Qual]		[varchar](30) NULL,
	[DSB08_Medical_Code_Value]		[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834DSBHistory ON ArchiveDataIO834DSBHistory ([mapArchiveIsCurrent] ASC,	[mapJobID] ASC,	[mapDirectionFlag] ASC)



-- *** DataIO834DTP *** --

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIO834DTP]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIO834DTP]	

CREATE TABLE [dbo].[DataIO834DTP](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	--[mapArchiveBeginDate]			datetime NULL,
	--[mapArchiveEndDate]			datetime NULL,
	--[mapArchiveBeginLogID]		int NULL,
	--[mapArchiveEndLogID]			int NULL,
	--[mapArchiveDeleteLogID]		int NULL,
	--[mapArchiveIsCurrentFlag]		bit NOT NULL DEFAULT (0),
	--[mapArchiveIsDeletedFlag]		bit NOT NULL DEFAULT (0),
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint IDENTITY(1,1) NOT NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[DTP01_Date_Time_Qualifier]		[varchar](30) NULL,
	[DTP02_Date_Time_Format_Qual]	[varchar](30) NULL,
	[DTP03_Date_Time_Period]		[varchar](35) NULL
)
CREATE CLUSTERED INDEX IX_DataIO834DTP ON DataIO834DTP (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834DTP]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834DTP]	

CREATE TABLE [dbo].[ArchiveDataIO834DTP](
	[mapRecordID]					bigint NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[DTP01_Date_Time_Qualifier]		[varchar](30) NULL,
	[DTP02_Date_Time_Format_Qual]	[varchar](30) NULL,
	[DTP03_Date_Time_Period]		[varchar](35) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834DTP ON ArchiveDataIO834DTP (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834DTPHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834DTPHistory]

CREATE TABLE [dbo].[ArchiveDataIO834DTPHistory](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[DTP01_Date_Time_Qualifier]		[varchar](30) NULL,
	[DTP02_Date_Time_Format_Qual]	[varchar](30) NULL,
	[DTP03_Date_Time_Period]		[varchar](35) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834DTPHistory ON ArchiveDataIO834DTPHistory ([mapArchiveIsCurrent] ASC,	[mapJobID] ASC,	[mapDirectionFlag] ASC)



-- *** DataIO834GE *** --

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIO834GE]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIO834GE]	

CREATE TABLE [dbo].[DataIO834GE](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	--[mapArchiveBeginDate]			datetime NULL,
	--[mapArchiveEndDate]			datetime NULL,
	--[mapArchiveBeginLogID]		int NULL,
	--[mapArchiveEndLogID]			int NULL,
	--[mapArchiveDeleteLogID]		int NULL,
	--[mapArchiveIsCurrentFlag]		bit NOT NULL DEFAULT (0),
	--[mapArchiveIsDeletedFlag]		bit NOT NULL DEFAULT (0),
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint IDENTITY(1,1) NOT NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[GE01_Number_Of_TS_Included]	[varchar](30) NULL,
	[GE02_Group_Ctrl_Number]		[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_DataIO834GE ON DataIO834GE (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834GE]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834GE]	

CREATE TABLE [dbo].[ArchiveDataIO834GE](
	[mapRecordID]					bigint NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[GE01_Number_Of_TS_Included]	[varchar](30) NULL,
	[GE02_Group_Ctrl_Number]		[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834GE ON ArchiveDataIO834GE (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834GEHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834GEHistory]

CREATE TABLE [dbo].[ArchiveDataIO834GEHistory](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
		[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[GE01_Number_Of_TS_Included]	[varchar](30) NULL,
	[GE02_Group_Ctrl_Number]		[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834GEHistory ON ArchiveDataIO834GEHistory ([mapArchiveIsCurrent] ASC,	[mapJobID] ASC,	[mapDirectionFlag] ASC)



-- *** DataIO834GS *** --

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIO834GS]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIO834GS]	

CREATE TABLE [dbo].[DataIO834GS](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	--[mapArchiveBeginDate]			datetime NULL,
	--[mapArchiveEndDate]			datetime NULL,
	--[mapArchiveBeginLogID]		int NULL,
	--[mapArchiveEndLogID]			int NULL,
	--[mapArchiveDeleteLogID]		int NULL,
	--[mapArchiveIsCurrentFlag]		bit NOT NULL DEFAULT (0),
	--[mapArchiveIsDeletedFlag]		bit NOT NULL DEFAULT (0),
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint IDENTITY(1,1) NOT NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[GS01_Functional_ID_Code]		[varchar](10) NULL,
	[GS02_Application_Sends_Code]	[varchar](30) NULL,
	[GS03_Application_Recs_Code]	[varchar](30) NULL,
	[GS04_Date]						[varchar](30) NULL,
	[GS05_Time]						[varchar](30) NULL,
	[GS06_Group_Ctrl_Number]		[varchar](30) NULL,
	[GS07_Responsible_Agency_Code]	[varchar](15) NULL,
	[GS08_Ver_Release_ID_Code]		[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_DataIO834GS ON DataIO834GS (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834GS]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834GS]	

CREATE TABLE [dbo].[ArchiveDataIO834GS](
	[mapRecordID]					bigint NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[GS01_Functional_ID_Code]		[varchar](10) NULL,
	[GS02_Application_Sends_Code]	[varchar](30) NULL,
	[GS03_Application_Recs_Code]	[varchar](30) NULL,
	[GS04_Date]						[varchar](30) NULL,
	[GS05_Time]						[varchar](30) NULL,
	[GS06_Group_Ctrl_Number]		[varchar](30) NULL,
	[GS07_Responsible_Agency_Code]	[varchar](15) NULL,
	[GS08_Ver_Release_ID_Code]		[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834GS ON ArchiveDataIO834GS (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834GSHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834GSHistory]

CREATE TABLE [dbo].[ArchiveDataIO834GSHistory](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[GS01_Functional_ID_Code]		[varchar](10) NULL,
	[GS02_Application_Sends_Code]	[varchar](30) NULL,
	[GS03_Application_Recs_Code]	[varchar](30) NULL,
	[GS04_Date]						[varchar](30) NULL,
	[GS05_Time]						[varchar](30) NULL,
	[GS06_Group_Ctrl_Number]		[varchar](30) NULL,
	[GS07_Responsible_Agency_Code]	[varchar](15) NULL,
	[GS08_Ver_Release_ID_Code]		[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834GSHistory ON ArchiveDataIO834GSHistory ([mapArchiveIsCurrent] ASC,	[mapJobID] ASC,	[mapDirectionFlag] ASC)



-- *** DataIO834HD *** --

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIO834HD]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIO834HD]	

CREATE TABLE [dbo].[DataIO834HD](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	--[mapArchiveBeginDate]			datetime NULL,
	--[mapArchiveEndDate]			datetime NULL,
	--[mapArchiveBeginLogID]		int NULL,
	--[mapArchiveEndLogID]			int NULL,
	--[mapArchiveDeleteLogID]		int NULL,
	--[mapArchiveIsCurrentFlag]		bit NOT NULL DEFAULT (0),
	--[mapArchiveIsDeletedFlag]		bit NOT NULL DEFAULT (0),
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint IDENTITY(1,1) NOT NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[HD01_Maintenance_Type_Code]	[varchar](30) NULL,
	[HD02_Maintain_Reason_Code]		[varchar](30) NULL,
	[HD03_Insurance_Line_Code]		[varchar](30) NULL,
	[HD04_Plan_Cvrg_Description]	[varchar](75) NULL,
	[HD05_Coverage_Level_Code]		[varchar](30) NULL,
	[HD06_Count]					[varchar](30) NULL,
	[HD07_Count]					[varchar](30) NULL,
	[HD08_Underwrite_Decide_Code]	[varchar](30) NULL,
	[HD09_Yes_No_Cond_Resp_Code]	[varchar](30) NULL,
	[HD10_Drug_House_Code]			[varchar](15) NULL,
	[HD11_Yes_No_Cond_Resp_Code]	[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_DataIO834HD ON DataIO834HD (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834HD]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834HD]	

CREATE TABLE [dbo].[ArchiveDataIO834HD](
	[mapRecordID]					bigint NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[HD01_Maintenance_Type_Code]	[varchar](30) NULL,
	[HD02_Maintain_Reason_Code]		[varchar](30) NULL,
	[HD03_Insurance_Line_Code]		[varchar](30) NULL,
	[HD04_Plan_Cvrg_Description]	[varchar](75) NULL,
	[HD05_Coverage_Level_Code]		[varchar](30) NULL,
	[HD06_Count]					[varchar](30) NULL,
	[HD07_Count]					[varchar](30) NULL,
	[HD08_Underwrite_Decide_Code]	[varchar](30) NULL,
	[HD09_Yes_No_Cond_Resp_Code]	[varchar](30) NULL,
	[HD10_Drug_House_Code]			[varchar](15) NULL,
	[HD11_Yes_No_Cond_Resp_Code]	[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834HD ON ArchiveDataIO834HD (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834HDHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834HDHistory]

CREATE TABLE [dbo].[ArchiveDataIO834HDHistory](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
		[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[HD01_Maintenance_Type_Code]	[varchar](30) NULL,
	[HD02_Maintain_Reason_Code]		[varchar](30) NULL,
	[HD03_Insurance_Line_Code]		[varchar](30) NULL,
	[HD04_Plan_Cvrg_Description]	[varchar](75) NULL,
	[HD05_Coverage_Level_Code]		[varchar](30) NULL,
	[HD06_Count]					[varchar](30) NULL,
	[HD07_Count]					[varchar](30) NULL,
	[HD08_Underwrite_Decide_Code]	[varchar](30) NULL,
	[HD09_Yes_No_Cond_Resp_Code]	[varchar](30) NULL,
	[HD10_Drug_House_Code]			[varchar](15) NULL,
	[HD11_Yes_No_Cond_Resp_Code]	[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834HDHistory ON ArchiveDataIO834HDHistory ([mapArchiveIsCurrent] ASC,	[mapJobID] ASC,	[mapDirectionFlag] ASC)



-- *** DataIO834HLH *** --

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIO834HLH]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIO834HLH]	

CREATE TABLE [dbo].[DataIO834HLH](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	--[mapArchiveBeginDate]			datetime NULL,
	--[mapArchiveEndDate]			datetime NULL,
	--[mapArchiveBeginLogID]		int NULL,
	--[mapArchiveEndLogID]			int NULL,
	--[mapArchiveDeleteLogID]		int NULL,
	--[mapArchiveIsCurrentFlag]		bit NOT NULL DEFAULT (0),
	--[mapArchiveIsDeletedFlag]		bit NOT NULL DEFAULT (0),
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint IDENTITY(1,1) NOT NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[HLH01_Health_Relate_Code]		[varchar](30) NULL,
	[HLH02_Height]					[varchar](30) NULL,
	[HLH03_Weight]					[varchar](30) NULL,
	[HLH04_Weight]					[varchar](30) NULL,
	[HLH05_Description]				[varchar](80) NULL,
	[HLH06_Current_Health_Code]		[varchar](30) NULL,
	[HLH07_Description]				[varchar](80) NULL
)
CREATE CLUSTERED INDEX IX_DataIO834HLH ON DataIO834HLH (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834HLH]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834HLH]	

CREATE TABLE [dbo].[ArchiveDataIO834HLH](
	[mapRecordID]					bigint NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[HLH01_Health_Relate_Code]		[varchar](30) NULL,
	[HLH02_Height]					[varchar](30) NULL,
	[HLH03_Weight]					[varchar](30) NULL,
	[HLH04_Weight]					[varchar](30) NULL,
	[HLH05_Description]				[varchar](80) NULL,
	[HLH06_Current_Health_Code]		[varchar](30) NULL,
	[HLH07_Description]				[varchar](80) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834HLH ON ArchiveDataIO834HLH (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834HLHHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834HLHHistory]

CREATE TABLE [dbo].[ArchiveDataIO834HLHHistory](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[HLH01_Health_Relate_Code]		[varchar](30) NULL,
	[HLH02_Height]					[varchar](30) NULL,
	[HLH03_Weight]					[varchar](30) NULL,
	[HLH04_Weight]					[varchar](30) NULL,
	[HLH05_Description]				[varchar](80) NULL,
	[HLH06_Current_Health_Code]		[varchar](30) NULL,
	[HLH07_Description]				[varchar](80) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834HLHHistory ON ArchiveDataIO834HLHHistory ([mapArchiveIsCurrent] ASC,	[mapJobID] ASC,	[mapDirectionFlag] ASC)



-- *** DataIO834ICM *** --

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIO834ICM]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIO834ICM]	

CREATE TABLE [dbo].[DataIO834ICM](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	--[mapArchiveBeginDate]			datetime NULL,
	--[mapArchiveEndDate]			datetime NULL,
	--[mapArchiveBeginLogID]		int NULL,
	--[mapArchiveEndLogID]			int NULL,
	--[mapArchiveDeleteLogID]		int NULL,
	--[mapArchiveIsCurrentFlag]		bit NOT NULL DEFAULT (0),
	--[mapArchiveIsDeletedFlag]		bit NOT NULL DEFAULT (0),
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint IDENTITY(1,1) NOT NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[ICM01_Frequency_Code]			[varchar](15) NULL,
	[ICM02_Monetary_Amount]			[varchar](30) NULL,
	[ICM03_Quantity]				[varchar](30) NULL,
	[ICM04_Location_Identifier]		[varchar](50) NULL,
	[ICM05_Salary_Grade]			[varchar](30) NULL,
	[ICM06_Currency_Code]			[varchar](15) NULL
)
CREATE CLUSTERED INDEX IX_DataIO834ICM ON DataIO834ICM (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834ICM]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834ICM]	

CREATE TABLE [dbo].[ArchiveDataIO834ICM](
	[mapRecordID]					bigint NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[ICM01_Frequency_Code]			[varchar](15) NULL,
	[ICM02_Monetary_Amount]			[varchar](30) NULL,
	[ICM03_Quantity]				[varchar](30) NULL,
	[ICM04_Location_Identifier]		[varchar](50) NULL,
	[ICM05_Salary_Grade]			[varchar](30) NULL,
	[ICM06_Currency_Code]			[varchar](15) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834ICM ON ArchiveDataIO834ICM (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834ICMHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834ICMHistory]

CREATE TABLE [dbo].[ArchiveDataIO834ICMHistory](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
		[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[ICM01_Frequency_Code]			[varchar](15) NULL,
	[ICM02_Monetary_Amount]			[varchar](30) NULL,
	[ICM03_Quantity]				[varchar](30) NULL,
	[ICM04_Location_Identifier]		[varchar](50) NULL,
	[ICM05_Salary_Grade]			[varchar](30) NULL,
	[ICM06_Currency_Code]			[varchar](15) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834ICMHistory ON ArchiveDataIO834ICMHistory ([mapArchiveIsCurrent] ASC,	[mapJobID] ASC,	[mapDirectionFlag] ASC)



-- *** DataIO834IDC *** --

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIO834IDC]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIO834IDC]	

CREATE TABLE [dbo].[DataIO834IDC](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	--[mapArchiveBeginDate]			datetime NULL,
	--[mapArchiveEndDate]			datetime NULL,
	--[mapArchiveBeginLogID]		int NULL,
	--[mapArchiveEndLogID]			int NULL,
	--[mapArchiveDeleteLogID]		int NULL,
	--[mapArchiveIsCurrentFlag]		bit NOT NULL DEFAULT (0),
	--[mapArchiveIsDeletedFlag]		bit NOT NULL DEFAULT (0),
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint IDENTITY(1,1) NOT NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[IDC01_Plan_Cvrg_Description]	[varchar](75) NULL,
	[IDC02_ID_Card_Type_Code]		[varchar](15) NULL,
	[IDC03_Quantity]				[varchar](30) NULL,
	[IDC04_Action_Code]				[varchar](15) NULL
)
CREATE CLUSTERED INDEX IX_DataIO834IDC ON DataIO834IDC (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834IDC]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834IDC]	

CREATE TABLE [dbo].[ArchiveDataIO834IDC](
	[mapRecordID]					bigint NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[IDC01_Plan_Cvrg_Description]	[varchar](75) NULL,
	[IDC02_ID_Card_Type_Code]		[varchar](15) NULL,
	[IDC03_Quantity]				[varchar](30) NULL,
	[IDC04_Action_Code]				[varchar](15) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834IDC ON ArchiveDataIO834IDC (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834IDCHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834IDCHistory]

CREATE TABLE [dbo].[ArchiveDataIO834IDCHistory](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[IDC01_Plan_Cvrg_Description]	[varchar](75) NULL,
	[IDC02_ID_Card_Type_Code]		[varchar](15) NULL,
	[IDC03_Quantity]				[varchar](30) NULL,
	[IDC04_Action_Code]				[varchar](15) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834IDCHistory ON ArchiveDataIO834IDCHistory ([mapArchiveIsCurrent] ASC,	[mapJobID] ASC,	[mapDirectionFlag] ASC)



-- *** DataIO834IEA *** --

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIO834IEA]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIO834IEA]	

CREATE TABLE [dbo].[DataIO834IEA](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	--[mapArchiveBeginDate]			datetime NULL,
	--[mapArchiveEndDate]			datetime NULL,
	--[mapArchiveBeginLogID]		int NULL,
	--[mapArchiveEndLogID]			int NULL,
	--[mapArchiveDeleteLogID]		int NULL,
	--[mapArchiveIsCurrentFlag]		bit NOT NULL DEFAULT (0),
	--[mapArchiveIsDeletedFlag]		bit NOT NULL DEFAULT (0),
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint IDENTITY(1,1) NOT NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[IEA01_Num_Of_Incl_Funct_Group]	[varchar](30) NULL,
	[IEA02_Inter_Ctrl_Number]		[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_DataIO834IEA ON DataIO834IEA (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834IEA]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834IEA]	

CREATE TABLE [dbo].[ArchiveDataIO834IEA](
	[mapRecordID]					bigint NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
		[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[IEA01_Num_Of_Incl_Funct_Group]	[varchar](30) NULL,
	[IEA02_Inter_Ctrl_Number]		[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834IEA ON ArchiveDataIO834IEA (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834IEAHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834IEAHistory]

CREATE TABLE [dbo].[ArchiveDataIO834IEAHistory](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[IEA01_Num_Of_Incl_Funct_Group]	[varchar](30) NULL,
	[IEA02_Inter_Ctrl_Number]		[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834IEAHistory ON ArchiveDataIO834IEAHistory ([mapArchiveIsCurrent] ASC,	[mapJobID] ASC,	[mapDirectionFlag] ASC)



-- *** DataIO834INS *** --

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIO834INS]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIO834INS]	

CREATE TABLE [dbo].[DataIO834INS](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	--[mapArchiveBeginDate]			datetime NULL,
	--[mapArchiveEndDate]			datetime NULL,
	--[mapArchiveBeginLogID]		int NULL,
	--[mapArchiveEndLogID]			int NULL,
	--[mapArchiveDeleteLogID]		int NULL,
	--[mapArchiveIsCurrentFlag]		bit NOT NULL DEFAULT (0),
	--[mapArchiveIsDeletedFlag]		bit NOT NULL DEFAULT (0),
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint IDENTITY(1,1) NOT NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[INS01_Yes_No_Cond_Resp_Code]	[varchar](15) NULL,
	[INS02_Individual_Relat_Code]	[varchar](10) NULL,
	[INS03_Maintenance_Type_Code]	[varchar](10) NULL,
	[INS04_Maintain_Reason_Code]	[varchar](30) NULL,
	[INS05_Benefit_Status_Code]		[varchar](30) NULL,
	[INS06_Medicare_Plan_Code]		[varchar](50) NULL,
	[INS07_COBRA_Qual_Event_Code]	[varchar](30) NULL,
	[INS08_Employment_Status_Code]	[varchar](30) NULL,
	[INS09_Student_Status_Code]		[varchar](30) NULL,
	[INS10_Yes_No_Cond_Resp_Code]	[varchar](30) NULL,
	[INS11_Date_Time_Format_Qual]	[varchar](30) NULL,
	[INS12_Date_Time_Period]		[varchar](35) NULL,
	[INS13_Confident_Code]			[varchar](10) NULL,
	[INS14_City_Name]				[varchar](75) NULL,
	[INS15_State_Or_Prov_Code]		[varchar](75) NULL,
	[INS16_Country_Code]			[varchar](75) NULL,
	[INS17_Number]					[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_DataIO834INS ON DataIO834INS (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834INS]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834INS]	

CREATE TABLE [dbo].[ArchiveDataIO834INS](
	[mapRecordID]					bigint NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
		[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[INS01_Yes_No_Cond_Resp_Code]	[varchar](15) NULL,
	[INS02_Individual_Relat_Code]	[varchar](10) NULL,
	[INS03_Maintenance_Type_Code]	[varchar](10) NULL,
	[INS04_Maintain_Reason_Code]	[varchar](30) NULL,
	[INS05_Benefit_Status_Code]		[varchar](30) NULL,
	[INS06_Medicare_Plan_Code]		[varchar](50) NULL,
	[INS07_COBRA_Qual_Event_Code]	[varchar](30) NULL,
	[INS08_Employment_Status_Code]	[varchar](30) NULL,
	[INS09_Student_Status_Code]		[varchar](30) NULL,
	[INS10_Yes_No_Cond_Resp_Code]	[varchar](30) NULL,
	[INS11_Date_Time_Format_Qual]	[varchar](30) NULL,
	[INS12_Date_Time_Period]		[varchar](35) NULL,
	[INS13_Confident_Code]			[varchar](10) NULL,
	[INS14_City_Name]				[varchar](75) NULL,
	[INS15_State_Or_Prov_Code]		[varchar](75) NULL,
	[INS16_Country_Code]			[varchar](75) NULL,
	[INS17_Number]					[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834INS ON ArchiveDataIO834INS (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834INSHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834INSHistory]

CREATE TABLE [dbo].[ArchiveDataIO834INSHistory](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[INS01_Yes_No_Cond_Resp_Code]	[varchar](15) NULL,
	[INS02_Individual_Relat_Code]	[varchar](10) NULL,
	[INS03_Maintenance_Type_Code]	[varchar](10) NULL,
	[INS04_Maintain_Reason_Code]	[varchar](30) NULL,
	[INS05_Benefit_Status_Code]		[varchar](30) NULL,
	[INS06_Medicare_Plan_Code]		[varchar](50) NULL,
	[INS07_COBRA_Qual_Event_Code]	[varchar](30) NULL,
	[INS08_Employment_Status_Code]	[varchar](30) NULL,
	[INS09_Student_Status_Code]		[varchar](30) NULL,
	[INS10_Yes_No_Cond_Resp_Code]	[varchar](30) NULL,
	[INS11_Date_Time_Format_Qual]	[varchar](30) NULL,
	[INS12_Date_Time_Period]		[varchar](35) NULL,
	[INS13_Confident_Code]			[varchar](10) NULL,
	[INS14_City_Name]				[varchar](75) NULL,
	[INS15_State_Or_Prov_Code]		[varchar](75) NULL,
	[INS16_Country_Code]			[varchar](75) NULL,
	[INS17_Number]					[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834INSHistory ON ArchiveDataIO834INSHistory ([mapArchiveIsCurrent] ASC,	[mapJobID] ASC,	[mapDirectionFlag] ASC)



-- *** DataIO834ISA *** --

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIO834ISA]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIO834ISA]	

CREATE TABLE [dbo].[DataIO834ISA](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	--[mapArchiveBeginDate]			datetime NULL,
	--[mapArchiveEndDate]			datetime NULL,
	--[mapArchiveBeginLogID]		int NULL,
	--[mapArchiveEndLogID]			int NULL,
	--[mapArchiveDeleteLogID]		int NULL,
	--[mapArchiveIsCurrentFlag]		bit NOT NULL DEFAULT (0),
	--[mapArchiveIsDeletedFlag]		bit NOT NULL DEFAULT (0),
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint IDENTITY(1,1) NOT NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[ISA01_Author_Info_Qualifier]	[varchar](15) NULL,
	[ISA02_Author_Information]		[varchar](30) NULL,
	[ISA03_Security_Info_Qual]		[varchar](30) NULL,
	[ISA04_Security_Information]	[varchar](30) NULL,
	[ISA05_Interchange_ID_Qual]		[varchar](30) NULL,
	[ISA06_Interchange_Sender_ID]	[varchar](30) NULL,
	[ISA07_Interchange_ID_Qual]		[varchar](30) NULL,
	[ISA08_Interchange_Receiver_ID] [varchar](30) NULL,
	[ISA09_Interchange_Date]		[varchar](30) NULL,
	[ISA10_Interchange_Time]		[varchar](30) NULL,
	[ISA11_Inter_Ctrl_Stand_Ident]	[varchar](30) NULL,
	[ISA12_Inter_Version_Num]		[varchar](30) NULL,
	[ISA13_Inter_Ctrl_Number]		[varchar](30) NULL,
	[ISA14_Ack_Requested]			[varchar](10) NULL,
	[ISA15_Usage_Indicator]			[varchar](10) NULL,
	[ISA16_Component_Elem_Sepera]	[varchar](10) NULL
)
CREATE CLUSTERED INDEX IX_DataIO834ISA ON DataIO834ISA (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834ISA]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834ISA]	

CREATE TABLE [dbo].[ArchiveDataIO834ISA](
	[mapRecordID]					bigint NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[ISA01_Author_Info_Qualifier]	[varchar](15) NULL,
	[ISA02_Author_Information]		[varchar](30) NULL,
	[ISA03_Security_Info_Qual]		[varchar](30) NULL,
	[ISA04_Security_Information]	[varchar](30) NULL,
	[ISA05_Interchange_ID_Qual]		[varchar](30) NULL,
	[ISA06_Interchange_Sender_ID]	[varchar](30) NULL,
	[ISA07_Interchange_ID_Qual]		[varchar](30) NULL,
	[ISA08_Interchange_Receiver_ID] [varchar](30) NULL,
	[ISA09_Interchange_Date]		[varchar](30) NULL,
	[ISA10_Interchange_Time]		[varchar](30) NULL,
	[ISA11_Inter_Ctrl_Stand_Ident]	[varchar](30) NULL,
	[ISA12_Inter_Version_Num]		[varchar](30) NULL,
	[ISA13_Inter_Ctrl_Number]		[varchar](30) NULL,
	[ISA14_Ack_Requested]			[varchar](10) NULL,
	[ISA15_Usage_Indicator]			[varchar](10) NULL,
	[ISA16_Component_Elem_Sepera]	[varchar](10) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834ISA ON ArchiveDataIO834ISA (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834ISAHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834ISAHistory]

CREATE TABLE [dbo].[ArchiveDataIO834ISAHistory](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[ISA01_Author_Info_Qualifier]	[varchar](15) NULL,
	[ISA02_Author_Information]		[varchar](30) NULL,
	[ISA03_Security_Info_Qual]		[varchar](30) NULL,
	[ISA04_Security_Information]	[varchar](30) NULL,
	[ISA05_Interchange_ID_Qual]		[varchar](30) NULL,
	[ISA06_Interchange_Sender_ID]	[varchar](30) NULL,
	[ISA07_Interchange_ID_Qual]		[varchar](30) NULL,
	[ISA08_Interchange_Receiver_ID] [varchar](30) NULL,
	[ISA09_Interchange_Date]		[varchar](30) NULL,
	[ISA10_Interchange_Time]		[varchar](30) NULL,
	[ISA11_Inter_Ctrl_Stand_Ident]	[varchar](30) NULL,
	[ISA12_Inter_Version_Num]		[varchar](30) NULL,
	[ISA13_Inter_Ctrl_Number]		[varchar](30) NULL,
	[ISA14_Ack_Requested]			[varchar](10) NULL,
	[ISA15_Usage_Indicator]			[varchar](10) NULL,
	[ISA16_Component_Elem_Sepera]	[varchar](10) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834ISAHistory ON ArchiveDataIO834ISAHistory ([mapArchiveIsCurrent] ASC,	[mapJobID] ASC,	[mapDirectionFlag] ASC)


-- *** DataIO834LUI *** --

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIO834LUI]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIO834LUI]	

CREATE TABLE [dbo].[DataIO834LUI](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	--[mapArchiveBeginDate]			datetime NULL,
	--[mapArchiveEndDate]			datetime NULL,
	--[mapArchiveBeginLogID]		int NULL,
	--[mapArchiveEndLogID]			int NULL,
	--[mapArchiveDeleteLogID]		int NULL,
	--[mapArchiveIsCurrentFlag]		bit NOT NULL DEFAULT (0),
	--[mapArchiveIsDeletedFlag]		bit NOT NULL DEFAULT (0),
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint IDENTITY(1,1) NOT NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[LUI01_ID_Code_Qualifier]		[varchar](15) NULL,
	[LUI02_ID_Code]					[varchar](80) NULL,
	[LUI03_Description]				[varchar](80) NULL,
	[LUI04_Use_Of_Lang_Indica]		[varchar](15) NULL,
	[LUI05_Language_Prof_Indica]	[varchar](15) NULL
)
CREATE CLUSTERED INDEX IX_DataIO834LUI ON DataIO834LUI (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834LUI]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834LUI]	

CREATE TABLE [dbo].[ArchiveDataIO834LUI](
	[mapRecordID]					bigint NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
		[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[LUI01_ID_Code_Qualifier]		[varchar](15) NULL,
	[LUI02_ID_Code]					[varchar](80) NULL,
	[LUI03_Description]				[varchar](80) NULL,
	[LUI04_Use_Of_Lang_Indica]		[varchar](15) NULL,
	[LUI05_Language_Prof_Indica]	[varchar](15) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834LUI ON ArchiveDataIO834LUI (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834LUIHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834LUIHistory]

CREATE TABLE [dbo].[ArchiveDataIO834LUIHistory](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[LUI01_ID_Code_Qualifier]		[varchar](15) NULL,
	[LUI02_ID_Code]					[varchar](80) NULL,
	[LUI03_Description]				[varchar](80) NULL,
	[LUI04_Use_Of_Lang_Indica]		[varchar](15) NULL,
	[LUI05_Language_Prof_Indica]	[varchar](15) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834LUIHistory ON ArchiveDataIO834LUIHistory ([mapArchiveIsCurrent] ASC,	[mapJobID] ASC,	[mapDirectionFlag] ASC)



-- *** DataIO834LX *** --

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIO834LX]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIO834LX]	

CREATE TABLE [dbo].[DataIO834LX](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	--[mapArchiveBeginDate]			datetime NULL,
	--[mapArchiveEndDate]			datetime NULL,
	--[mapArchiveBeginLogID]		int NULL,
	--[mapArchiveEndLogID]			int NULL,
	--[mapArchiveDeleteLogID]		int NULL,
	--[mapArchiveIsCurrentFlag]		bit NOT NULL DEFAULT (0),
	--[mapArchiveIsDeletedFlag]		bit NOT NULL DEFAULT (0),
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint IDENTITY(1,1) NOT NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[LX01_Assigned_Number]			[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_DataIO834LX ON DataIO834LX (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834LX]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834LX]	

CREATE TABLE [dbo].[ArchiveDataIO834LX](
	[mapRecordID]					bigint NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[LX01_Assigned_Number]			[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834LX ON ArchiveDataIO834LX (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834LXHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834LXHistory]

CREATE TABLE [dbo].[ArchiveDataIO834LXHistory](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
		[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[LX01_Assigned_Number]			[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834LXHistory ON ArchiveDataIO834LXHistory ([mapArchiveIsCurrent] ASC,	[mapJobID] ASC,	[mapDirectionFlag] ASC)



-- *** DataIO834N1 *** --

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIO834N1]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIO834N1]	

CREATE TABLE [dbo].[DataIO834N1](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	--[mapArchiveBeginDate]			datetime NULL,
	--[mapArchiveEndDate]			datetime NULL,
	--[mapArchiveBeginLogID]		int NULL,
	--[mapArchiveEndLogID]			int NULL,
	--[mapArchiveDeleteLogID]		int NULL,
	--[mapArchiveIsCurrentFlag]		bit NOT NULL DEFAULT (0),
	--[mapArchiveIsDeletedFlag]		bit NOT NULL DEFAULT (0),
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint IDENTITY(1,1) NOT NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[N101_Entity_ID_Code]			[varchar](10) NULL,
	[N102_Name]						[varchar](100) NULL,
	[N103_ID_Code_Qualifier]		[varchar](10) NULL,
	[N104_ID_Code]					[varchar](100) NULL,
	[N105_Entity_Relat_Code]		[varchar](2) NULL,
	[N106_Entity_ID_Code]			[varchar](3) NULL
)
CREATE CLUSTERED INDEX IX_DataIO834N1 ON DataIO834N1 (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834N1]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834N1]	

CREATE TABLE [dbo].[ArchiveDataIO834N1](
	[mapRecordID]					bigint NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[N101_Entity_ID_Code]			[varchar](10) NULL,
	[N102_Name]						[varchar](100) NULL,
	[N103_ID_Code_Qualifier]		[varchar](10) NULL,
	[N104_ID_Code]					[varchar](100) NULL,
	[N105_Entity_Relat_Code]		[varchar](2) NULL,
	[N106_Entity_ID_Code]			[varchar](3) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834N1 ON ArchiveDataIO834N1 (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834N1History]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834N1History]

CREATE TABLE [dbo].[ArchiveDataIO834N1History](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
		[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[N101_Entity_ID_Code]			[varchar](10) NULL,
	[N102_Name]						[varchar](100) NULL,
	[N103_ID_Code_Qualifier]		[varchar](10) NULL,
	[N104_ID_Code]					[varchar](100) NULL,
	[N105_Entity_Relat_Code]		[varchar](2) NULL,
	[N106_Entity_ID_Code]			[varchar](3) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834N1History ON ArchiveDataIO834N1History ([mapArchiveIsCurrent] ASC,	[mapJobID] ASC,	[mapDirectionFlag] ASC)



-- *** DataIO834N3 *** --

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIO834N3]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIO834N3]	

CREATE TABLE [dbo].[DataIO834N3](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	--[mapArchiveBeginDate]			datetime NULL,
	--[mapArchiveEndDate]			datetime NULL,
	--[mapArchiveBeginLogID]		int NULL,
	--[mapArchiveEndLogID]			int NULL,
	--[mapArchiveDeleteLogID]		int NULL,
	--[mapArchiveIsCurrentFlag]		bit NOT NULL DEFAULT (0),
	--[mapArchiveIsDeletedFlag]		bit NOT NULL DEFAULT (0),
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint IDENTITY(1,1) NOT NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[N301_Address_Information]		[varchar](75) NULL,
	[N302_Address_Information]		[varchar](75) NULL
)
CREATE CLUSTERED INDEX IX_DataIO834N3 ON DataIO834N3 (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834N3]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834N3]	

CREATE TABLE [dbo].[ArchiveDataIO834N3](
	[mapRecordID]					bigint NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[N301_Address_Information]		[varchar](75) NULL,
	[N302_Address_Information]		[varchar](75) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834N3 ON ArchiveDataIO834N3 (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834N3History]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834N3History]

CREATE TABLE [dbo].[ArchiveDataIO834N3History](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[N301_Address_Information]		[varchar](75) NULL,
	[N302_Address_Information]		[varchar](75) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834N3History ON ArchiveDataIO834N3History ([mapArchiveIsCurrent] ASC,	[mapJobID] ASC,	[mapDirectionFlag] ASC)



-- *** DataIO834N4 *** --

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIO834N4]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIO834N4]	

CREATE TABLE [dbo].[DataIO834N4](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	--[mapArchiveBeginDate]			datetime NULL,
	--[mapArchiveEndDate]			datetime NULL,
	--[mapArchiveBeginLogID]		int NULL,
	--[mapArchiveEndLogID]			int NULL,
	--[mapArchiveDeleteLogID]		int NULL,
	--[mapArchiveIsCurrentFlag]		bit NOT NULL DEFAULT (0),
	--[mapArchiveIsDeletedFlag]		bit NOT NULL DEFAULT (0),
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint IDENTITY(1,1) NOT NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[N401_City_Name]				[varchar](75) NULL,
	[N402_State_Or_Prov_Code]		[varchar](75) NULL,
	[N403_Postal_Code]				[varchar](75) NULL,
	[N404_Country_Code]				[varchar](100) NULL,
	[N405_Location_Qualifier]		[varchar](15) NULL,
	[N406_Location_Identifier]		[varchar](75) NULL
)
CREATE CLUSTERED INDEX IX_DataIO834N4 ON DataIO834N4 (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834N4]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834N4]	

CREATE TABLE [dbo].[ArchiveDataIO834N4](
	[mapRecordID]					bigint NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[N401_City_Name]				[varchar](75) NULL,
	[N402_State_Or_Prov_Code]		[varchar](75) NULL,
	[N403_Postal_Code]				[varchar](75) NULL,
	[N404_Country_Code]				[varchar](100) NULL,
	[N405_Location_Qualifier]		[varchar](15) NULL,
	[N406_Location_Identifier]		[varchar](75) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834N4 ON ArchiveDataIO834N4 (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834N4History]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834N4History]

CREATE TABLE [dbo].[ArchiveDataIO834N4History](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[N401_City_Name]				[varchar](75) NULL,
	[N402_State_Or_Prov_Code]		[varchar](75) NULL,
	[N403_Postal_Code]				[varchar](75) NULL,
	[N404_Country_Code]				[varchar](100) NULL,
	[N405_Location_Qualifier]		[varchar](15) NULL,
	[N406_Location_Identifier]		[varchar](75) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834N4History ON ArchiveDataIO834N4History ([mapArchiveIsCurrent] ASC,	[mapJobID] ASC,	[mapDirectionFlag] ASC)



-- *** DataIO834NM1 *** --

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIO834NM1]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIO834NM1]	

CREATE TABLE [dbo].[DataIO834NM1](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	--[mapArchiveBeginDate]			datetime NULL,
	--[mapArchiveEndDate]			datetime NULL,
	--[mapArchiveBeginLogID]		int NULL,
	--[mapArchiveEndLogID]			int NULL,
	--[mapArchiveDeleteLogID]		int NULL,
	--[mapArchiveIsCurrentFlag]		bit NOT NULL DEFAULT (0),
	--[mapArchiveIsDeletedFlag]		bit NOT NULL DEFAULT (0),
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint IDENTITY(1,1) NOT NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[NM101_Entity_ID_Code]			[varchar](15) NULL,
	[NM102_Entity_Type_Qualifier]	[varchar](15) NULL,
	[NM103_Name_Last_Org_Name]		[varchar](75) NULL,
	[NM104_Name_First]				[varchar](75) NULL,
	[NM105_Name_Middle]				[varchar](75) NULL,
	[NM106_Name_Prefix]				[varchar](30) NULL,
	[NM107_Name_Suffix]				[varchar](30) NULL,
	[NM108_ID_Code_Qualifier]		[varchar](30) NULL,
	[NM109_ID_Code]					[varchar](80) NULL,
	[NM110_Entity_Relat_Code]		[varchar](10) NULL,
	[NM111_Entity_ID_Code]			[varchar](15) NULL
)
CREATE CLUSTERED INDEX IX_DataIO834NM1 ON DataIO834NM1 (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834NM1]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834NM1]	

CREATE TABLE [dbo].[ArchiveDataIO834NM1](
	[mapRecordID]					bigint NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[NM101_Entity_ID_Code]			[varchar](15) NULL,
	[NM102_Entity_Type_Qualifier]	[varchar](15) NULL,
	[NM103_Name_Last_Org_Name]		[varchar](75) NULL,
	[NM104_Name_First]				[varchar](75) NULL,
	[NM105_Name_Middle]				[varchar](75) NULL,
	[NM106_Name_Prefix]				[varchar](30) NULL,
	[NM107_Name_Suffix]				[varchar](30) NULL,
	[NM108_ID_Code_Qualifier]		[varchar](30) NULL,
	[NM109_ID_Code]					[varchar](80) NULL,
	[NM110_Entity_Relat_Code]		[varchar](10) NULL,
	[NM111_Entity_ID_Code]			[varchar](15) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834NM1 ON ArchiveDataIO834NM1 (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834NM1History]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834NM1History]

CREATE TABLE [dbo].[ArchiveDataIO834NM1History](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
		[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[NM101_Entity_ID_Code]			[varchar](15) NULL,
	[NM102_Entity_Type_Qualifier]	[varchar](15) NULL,
	[NM103_Name_Last_Org_Name]		[varchar](75) NULL,
	[NM104_Name_First]				[varchar](75) NULL,
	[NM105_Name_Middle]				[varchar](75) NULL,
	[NM106_Name_Prefix]				[varchar](30) NULL,
	[NM107_Name_Suffix]				[varchar](30) NULL,
	[NM108_ID_Code_Qualifier]		[varchar](30) NULL,
	[NM109_ID_Code]					[varchar](80) NULL,
	[NM110_Entity_Relat_Code]		[varchar](10) NULL,
	[NM111_Entity_ID_Code]			[varchar](15) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834NM1History ON ArchiveDataIO834NM1History ([mapArchiveIsCurrent] ASC,	[mapJobID] ASC,	[mapDirectionFlag] ASC)



-- *** DataIO834PER *** --

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIO834PER]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIO834PER]	

CREATE TABLE [dbo].[DataIO834PER](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	--[mapArchiveBeginDate]			datetime NULL,
	--[mapArchiveEndDate]			datetime NULL,
	--[mapArchiveBeginLogID]		int NULL,
	--[mapArchiveEndLogID]			int NULL,
	--[mapArchiveDeleteLogID]		int NULL,
	--[mapArchiveIsCurrentFlag]		bit NOT NULL DEFAULT (0),
	--[mapArchiveIsDeletedFlag]		bit NOT NULL DEFAULT (0),
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint IDENTITY(1,1) NOT NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[PER01_Contact_Funct_Code]		[varchar](15) NULL,
	[PER02_Name]					[varchar](60) NULL,
	[PER03_Comm_Number_Qual]		[varchar](15) NULL,
	[PER04_Comm_Number]				[varchar](80) NULL,
	[PER05_Comm_Number_Qual]		[varchar](15) NULL,
	[PER06_Comm_Number]				[varchar](80) NULL,
	[PER07_Comm_Number_Qual]		[varchar](15) NULL,
	[PER08_Comm_Number]				[varchar](80) NULL,
	[PER09_Contact_Inq_Reference]	[varchar](20) NULL
)
CREATE CLUSTERED INDEX IX_DataIO834PER ON DataIO834PER (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834PER]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834PER]	

CREATE TABLE [dbo].[ArchiveDataIO834PER](
	[mapRecordID]					bigint NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
		[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[PER01_Contact_Funct_Code]		[varchar](15) NULL,
	[PER02_Name]					[varchar](60) NULL,
	[PER03_Comm_Number_Qual]		[varchar](15) NULL,
	[PER04_Comm_Number]				[varchar](80) NULL,
	[PER05_Comm_Number_Qual]		[varchar](15) NULL,
	[PER06_Comm_Number]				[varchar](80) NULL,
	[PER07_Comm_Number_Qual]		[varchar](15) NULL,
	[PER08_Comm_Number]				[varchar](80) NULL,
	[PER09_Contact_Inq_Reference]	[varchar](20) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834PER ON ArchiveDataIO834PER (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834PERHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834PERHistory]

CREATE TABLE [dbo].[ArchiveDataIO834PERHistory](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[PER01_Contact_Funct_Code]		[varchar](15) NULL,
	[PER02_Name]					[varchar](60) NULL,
	[PER03_Comm_Number_Qual]		[varchar](15) NULL,
	[PER04_Comm_Number]				[varchar](80) NULL,
	[PER05_Comm_Number_Qual]		[varchar](15) NULL,
	[PER06_Comm_Number]				[varchar](80) NULL,
	[PER07_Comm_Number_Qual]		[varchar](15) NULL,
	[PER08_Comm_Number]				[varchar](80) NULL,
	[PER09_Contact_Inq_Reference]	[varchar](20) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834PERHistory ON ArchiveDataIO834PERHistory ([mapArchiveIsCurrent] ASC,	[mapJobID] ASC,	[mapDirectionFlag] ASC)



-- *** DataIO834PLA *** --

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIO834PLA]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIO834PLA]	

CREATE TABLE [dbo].[DataIO834PLA](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	--[mapArchiveBeginDate]			datetime NULL,
	--[mapArchiveEndDate]			datetime NULL,
	--[mapArchiveBeginLogID]		int NULL,
	--[mapArchiveEndLogID]			int NULL,
	--[mapArchiveDeleteLogID]		int NULL,
	--[mapArchiveIsCurrentFlag]		bit NOT NULL DEFAULT (0),
	--[mapArchiveIsDeletedFlag]		bit NOT NULL DEFAULT (0),
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint IDENTITY(1,1) NOT NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[PLA01_Action_Code]				[varchar](15) NULL,
	[PLA02_Entity_ID_Code]			[varchar](15) NULL,
	[PLA03_Date]					[varchar](30) NULL,
	[PLA04_Time]					[varchar](30) NULL,
	[PLA05_Maintain_Reason_Code]	[varchar](15) NULL
)
CREATE CLUSTERED INDEX IX_DataIO834PLA ON DataIO834PLA (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834PLA]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834PLA]	

CREATE TABLE [dbo].[ArchiveDataIO834PLA](
	[mapRecordID]					bigint NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[PLA01_Action_Code]				[varchar](15) NULL,
	[PLA02_Entity_ID_Code]			[varchar](15) NULL,
	[PLA03_Date]					[varchar](30) NULL,
	[PLA04_Time]					[varchar](30) NULL,
	[PLA05_Maintain_Reason_Code]	[varchar](15) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834PLA ON ArchiveDataIO834PLA (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834PLAHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834PLAHistory]

CREATE TABLE [dbo].[ArchiveDataIO834PLAHistory](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[PLA01_Action_Code]				[varchar](15) NULL,
	[PLA02_Entity_ID_Code]			[varchar](15) NULL,
	[PLA03_Date]					[varchar](30) NULL,
	[PLA04_Time]					[varchar](30) NULL,
	[PLA05_Maintain_Reason_Code]	[varchar](15) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834PLAHistory ON ArchiveDataIO834PLAHistory ([mapArchiveIsCurrent] ASC,	[mapJobID] ASC,	[mapDirectionFlag] ASC)



-- *** DataIO834REF *** --

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIO834REF]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIO834REF]	

CREATE TABLE [dbo].[DataIO834REF](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	--[mapArchiveBeginDate]			datetime NULL,
	--[mapArchiveEndDate]			datetime NULL,
	--[mapArchiveBeginLogID]		int NULL,
	--[mapArchiveEndLogID]			int NULL,
	--[mapArchiveDeleteLogID]		int NULL,
	--[mapArchiveIsCurrentFlag]		bit NOT NULL DEFAULT (0),
	--[mapArchiveIsDeletedFlag]		bit NOT NULL DEFAULT (0),
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint IDENTITY(1,1) NOT NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[REF01_Reference_Ident_Qual]	[varchar](100) NULL,
	[REF02_Reference_Ident]			[varchar](100) NULL,
	[REF03_Description]				[varchar](100) NULL,
	[REF04_Reference_Identifier]	[varchar](1) NULL
)
CREATE CLUSTERED INDEX IX_DataIO834REF ON DataIO834REF (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834REF]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834REF]	

CREATE TABLE [dbo].[ArchiveDataIO834REF](
	[mapRecordID]					bigint NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
		[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[REF01_Reference_Ident_Qual]	[varchar](100) NULL,
	[REF02_Reference_Ident]			[varchar](100) NULL,
	[REF03_Description]				[varchar](100) NULL,
	[REF04_Reference_Identifier]	[varchar](1) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834REF ON ArchiveDataIO834REF (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834REFHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834REFHistory]

CREATE TABLE [dbo].[ArchiveDataIO834REFHistory](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[REF01_Reference_Ident_Qual]	[varchar](100) NULL,
	[REF02_Reference_Ident]			[varchar](100) NULL,
	[REF03_Description]				[varchar](100) NULL,
	[REF04_Reference_Identifier]	[varchar](1) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834REFHistory ON ArchiveDataIO834REFHistory ([mapArchiveIsCurrent] ASC,	[mapJobID] ASC,	[mapDirectionFlag] ASC)



-- *** DataIO834SE *** --

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIO834SE]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIO834SE]	

CREATE TABLE [dbo].[DataIO834SE](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	--[mapArchiveBeginDate]			datetime NULL,
	--[mapArchiveEndDate]			datetime NULL,
	--[mapArchiveBeginLogID]		int NULL,
	--[mapArchiveEndLogID]			int NULL,
	--[mapArchiveDeleteLogID]		int NULL,
	--[mapArchiveIsCurrentFlag]		bit NOT NULL DEFAULT (0),
	--[mapArchiveIsDeletedFlag]		bit NOT NULL DEFAULT (0),
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint IDENTITY(1,1) NOT NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[SE01_Number_Of_Inc_Segs]		[varchar](30) NULL,
	[SE02_TS_Control_Number]		[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_DataIO834SE ON DataIO834SE (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834SE]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834SE]	

CREATE TABLE [dbo].[ArchiveDataIO834SE](
	[mapRecordID]					bigint NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[SE01_Number_Of_Inc_Segs]		[varchar](30) NULL,
	[SE02_TS_Control_Number]		[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834SE ON ArchiveDataIO834SE (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834SEHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834SEHistory]

CREATE TABLE [dbo].[ArchiveDataIO834SEHistory](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[SE01_Number_Of_Inc_Segs]		[varchar](30) NULL,
	[SE02_TS_Control_Number]		[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834SEHistory ON ArchiveDataIO834SEHistory ([mapArchiveIsCurrent] ASC,	[mapJobID] ASC,	[mapDirectionFlag] ASC)



-- *** DataIO834ST *** --

IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[DataIO834ST]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[DataIO834ST]	

CREATE TABLE [dbo].[DataIO834ST](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	--[mapArchiveBeginDate]			datetime NULL,
	--[mapArchiveEndDate]			datetime NULL,
	--[mapArchiveBeginLogID]		int NULL,
	--[mapArchiveEndLogID]			int NULL,
	--[mapArchiveDeleteLogID]		int NULL,
	--[mapArchiveIsCurrentFlag]		bit NOT NULL DEFAULT (0),
	--[mapArchiveIsDeletedFlag]		bit NOT NULL DEFAULT (0),
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint IDENTITY(1,1) NOT NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[ST01_TS_ID_Code]				[varchar](10) NULL,
	[ST02_TS_Control_Number]		[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_DataIO834ST ON DataIO834ST (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834ST]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834ST]	

CREATE TABLE [dbo].[ArchiveDataIO834ST](
	[mapRecordID]					bigint NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
		[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[ST01_TS_ID_Code]				[varchar](10) NULL,
	[ST02_TS_Control_Number]		[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834ST ON ArchiveDataIO834ST (mapJobID, mapDirectionFlag, mapClientID)


IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[ArchiveDataIO834STHistory]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[ArchiveDataIO834STHistory]

CREATE TABLE [dbo].[ArchiveDataIO834STHistory](
	[mapRecordID]					bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
	[mapDataChangeDate]				[dbo].[RecordChangeDate] NOT NULL,
	[mapArchiveBeginDate]			datetime NULL,
	[mapArchiveEndDate]				datetime NULL,
	[mapJobID]						int NOT NULL,
	[mapJobRunLogID]				int NOT NULL,
	[mapDirectionFlag]				int NOT NULL DEFAULT (1),
	[mapSystemID]					int NOT NULL,
	[mapClientID]					int NOT NULL,
	[mapRecordType]					varchar(10) NULL,
	[mapActionCode]					varchar(10) NULL,
	[mapErrorCode]					int NULL,	
	[mapArchiveBeginLogID] [int] NOT NULL,
	[mapArchiveEndLogID] [int] NOT NULL,
	[mapArchiveDeleteLogID] [int] NULL,
	[mapArchiveIsCurrent] [bit] NOT NULL,
	[mapArchiveIsDeleted] [bit] NOT NULL,
	[ClientKey] 					varchar(50) NULL,
	[SubscriberID]					varchar(50) NULL,
	[MemberID]						varchar(50) NULL,	
	[IsSubscriber]					int NULL,
	[RecordID]						bigint NULL,
	[ParentRecordID]				bigint NULL,
	[mapLoopID]						int NULL,
	[mapSegmentID]					int NULL,
	[mapDMTableID]					int NULL,
	[LoopRepeatCount]				int NULL,
	[SegmentRepeatCount]			int NULL,
	[ISARecordID]					int NULL,
	[GSRecordID]					int NULL,
	[STRecordID]					int NULL,
	[ProcessOrder]					int NULL,
	[IncludeInFile]					int NULL,
	[ArchiveData]					int NULL,	
	[ProductBAFFCode]				varchar(50) NULL,
	[OptionBAFFCode]				varchar(50) NULL,
	[CoverageLevelBAFFCode]			varchar(50) NULL,
	[AdditionalInformation]			varchar(255) NULL,
	[ClientProductID]				varchar(50) NULL,
	[ClientOptionID]				varchar(50) NULL,
	[ClientCoverageLevelID]			varchar(50) NULL,
	
	[ST01_TS_ID_Code]				[varchar](10) NULL,
	[ST02_TS_Control_Number]		[varchar](30) NULL
)
CREATE CLUSTERED INDEX IX_ArchiveDataIO834STHistory ON ArchiveDataIO834STHistory ([mapArchiveIsCurrent] ASC,	[mapJobID] ASC,	[mapDirectionFlag] ASC)


