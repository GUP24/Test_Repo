
CREATE TABLE dbo.DataIOPayDedDetailDD(
	mapRecordID				bigint IDENTITY(1,1) NOT NULL,
	mapDataChangeDate			dbo.RecordChangeDate NOT NULL,
	mapJobID					int NOT NULL,
	mapJobRunLogID			int NOT NULL,
	mapDirectionFlag			int NOT NULL DEFAULT (1),
	mapSystemID				int NOT NULL,
	mapClientID				int NOT NULL,
	mapRecordType				varchar(10) NULL,
	mapActionCode				varchar(10) NULL,
	mapErrorCode				int NULL,

	PayrollCompanyID			varchar(4) NULL,
	PayrollEmployeeID			varchar(9) NULL,
	PayrollDeductionCode		varchar(3) NULL,
	Filler1					varchar(4) NULL,
	PayrollFrequency			varchar(1) NULL,
	Filler2					varchar(1) NULL,
	PayrollEmployeeDrawAmount varchar(15) NULL,
	Filler3					varchar(10) NULL,
	PayrollTerminationDate	varchar(8) NULL,
	Filler4					varchar(51) NULL,
	PayrollRecordType			varchar(1) NULL,
 CONSTRAINT PK_DataIOPayDedDetailDD PRIMARY KEY NONCLUSTERED 
(
	mapRecordID ASC
)WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON, FILLFACTOR = 90) ON [PRIMARY]
) ON [PRIMARY]



CREATE TABLE dbo.ArchiveDataIOPayDedDetailDD(
	mapRecordID				bigint NOT NULL,
	mapArchiveBeginDate		smalldatetime NULL,
	mapArchiveEndDate			smalldatetime NULL,
	mapDataChangeDate			dbo.RecordChangeDate NOT NULL,
	mapJobID					int NOT NULL,
	mapJobRunLogID			int NOT NULL,
	mapDirectionFlag			int NOT NULL,
	mapSystemID				int NOT NULL,
	mapClientID				int NOT NULL,
	mapRecordType				varchar(10) NULL,
	mapActionCode				varchar(10) NULL,
	mapErrorCode				int NULL,
	mapArchiveBeginLogID		int NOT NULL,
	mapArchiveEndLogID		int NOT NULL,
	mapArchiveDeleteLogID		int NULL,
	mapArchiveIsCurrent		bit NOT NULL,
	mapArchiveIsDeleted		bit NOT NULL,
	
	PayrollCompanyID			varchar(4) NULL,
	PayrollEmployeeID			varchar(9) NULL,
	PayrollDeductionCode		varchar(3) NULL,
	Filler1					varchar(4) NULL,
	PayrollFrequency			varchar(1) NULL,
	Filler2					varchar(1) NULL,
	PayrollEmployeeDrawAmount varchar(15) NULL,
	Filler3					varchar(10) NULL,
	PayrollTerminationDate	varchar(8) NULL,
	Filler4					varchar(51) NULL,
	PayrollRecordType			varchar(1) NULL,
 CONSTRAINT PK_ArchiveDataIOPayDedDetailDD PRIMARY KEY CLUSTERED 
(
	mapRecordID ASC
)WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY]
) ON [PRIMARY]



CREATE TABLE dbo.ArchiveDataIOPayDedDetailDDHistory(
	mapRecordID				bigint IDENTITY(1,1) NOT NULL,
	mapArchiveBeginDate		smalldatetime NULL,
	mapArchiveEndDate			smalldatetime NULL,
	mapDataChangeDate			dbo.RecordChangeDate NOT NULL,
	mapJobID					int NOT NULL,
	mapJobRunLogID			int NOT NULL,
	mapDirectionFlag			int NOT NULL,
	mapSystemID				int NOT NULL,
	mapClientID				int NOT NULL,
	mapRecordType				varchar(10) NULL,
	mapActionCode				varchar(10) NULL,
	mapErrorCode				int NULL,
	mapArchiveBeginLogID		int NOT NULL,
	mapArchiveEndLogID		int NOT NULL,
	mapArchiveDeleteLogID		int NULL,
	mapArchiveIsCurrent		bit NOT NULL,
	mapArchiveIsDeleted		bit NOT NULL,
	
	PayrollCompanyID			varchar(4) NULL,
	PayrollEmployeeID			varchar(9) NULL,
	PayrollDeductionCode		varchar(3) NULL,
	Filler1					varchar(4) NULL,
	PayrollFrequency			varchar(1) NULL,
	Filler2					varchar(1) NULL,
	PayrollEmployeeDrawAmount varchar(15) NULL,
	Filler3					varchar(10) NULL,
	PayrollTerminationDate	varchar(8) NULL,
	Filler4					varchar(51) NULL,
	PayrollRecordType			varchar(1) NULL,
 CONSTRAINT PK_ArchiveDataIOPayDedDetailDDHistory PRIMARY KEY NONCLUSTERED 
(
	mapRecordID ASC
)WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY]
) ON [PRIMARY]