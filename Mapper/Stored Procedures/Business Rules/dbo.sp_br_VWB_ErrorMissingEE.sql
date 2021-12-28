create procedure stage.sp_br_VWB_ErrorMissingEE
								(
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will execute VWB Error Report logic for indication
			of EE which have coverage in Campus but are missing in the 
			file from Life70 (or DW converted to Life70 file format)

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		04/16/2007
									TD #2234 (BAEDI) and ITG #52315	

History:	
			
Notes:		

Sample:


	DECLARE @intJobsID				int

	
	SET 	@intJobsID 			= xxx

	EXEC sp_br_VWB_ErrorMissingEE		@intJobsID
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(255)

DECLARE @varLog					varchar(255)
DECLARE @intEmployersID			int
DECLARE @intLogLoadID			int
DECLARE @intMaxRecordID 		int  


DECLARE @intErrorCodesID 		int
DECLARE @iErrNo 				int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int
DECLARE @cErrorTypeDflt			char(1)
DECLARE @intTotalPersonsCount	int

DECLARE @varSelect 				varchar(8000)
DECLARE @vcMsg 					varchar(1000)

SET NOCOUNT ON


/*

	
	DECLARE @intJobsID				int
	
	SET 	@intJobsID 				= xxx
	
	
*/



/*************************************************************************
	Save Persons found in Campus and not in file to a temp table
*************************************************************************/
CREATE TABLE #t
(
	RecordID int Identity(1,1),
	PersonsID int,
	PersonsCoverageID int,
	ProductsID int,
	OptionsID int
)

INSERT INTO #t (PersonsID,PersonsCoverageID,ProductsID,OptionsID)

SELECT	DISTINCT P.PersonsID, PC.PersonsCoverageID, PC.ProductsID, PC.OptionsID
FROM	PersonsCampus P
			INNER JOIN PersonCoverageCampus PC
				ON 	PC.[mapJobsID]				= P.[mapJobsID]
				AND PC.[PersonsID] 				= P.[PersonsID]
			INNER JOIN camProducts PROD
				ON 	PROD.[EmployersID]		 	= PC.[EmployersID]
				AND PROD.[ProductsID] 			= PC.[ProductsID]
			INNER JOIN carVWBCCP c
				ON 	c.[ProductBAFFCode] 		= PROD.[EmployerKey]
				AND c.[mapJobsID] 				= P.[mapJobsID]
			LEFT JOIN DataInVWBLife70 DI
				ON 	DI.[mapJobsID] 				= P.[mapJobsID]
				AND	DI.[SocialSecurityNumber] 	= P.[SSN]
WHERE	P.[mapJobsID] = @intJobsID
AND		P.[eePersonStatusID] IN (10, 14)
AND		DI.[SocialSecurityNumber] IS NULL

UNION 

SELECT	DISTINCT P.PersonsID, PC.PersonsCoverageID, PC.ProductsID, PC.OptionsID
FROM	PersonsCampus P
			INNER JOIN AppPersonCoverageCampus PC
				ON 	PC.[mapJobsID] 				= P.[mapJobsID]
				AND PC.[PersonsID] 				= P.[PersonsID]
			INNER JOIN camProducts PROD
				ON 	PROD.[EmployersID]		 	= PC.[EmployersID]
				AND PROD.[ProductsID] 			= PC.[ProductsID]
			INNER JOIN carVWBCCP c
				ON 	c.[ProductBAFFCode] 		= PROD.[EmployerKey]
				AND c.[mapJobsID] 				= P.[mapJobsID]
			LEFT JOIN DataInVWBLife70 DI
				ON 	DI.[mapJobsID] 				= P.[mapJobsID]
				AND	DI.[SocialSecurityNumber] 	= P.[SSN]
WHERE	P.[mapJobsID] = @intJobsID
AND		P.[eePersonStatusID] IN (10, 14)
AND		DI.[SocialSecurityNumber] IS NULL


SELECT 	@intTotalPersonsCount = COUNT(*)
FROM	#t

/*************************************************************************
	If no records exist in Campus with active VWB coverage which were
	omitted from the VWB file then exit procedure
*************************************************************************/
IF(@intTotalPersonsCount = 0)
	GOTO ExitBR

/*************************************************************************
	Get Current Load Log ID
*************************************************************************/

EXEC sp_dp_GetCurrentLoadLogID @intJobsID, @intLogLoadID OUTPUT

/*************************************************************************
	Get Employers ID
*************************************************************************/

SELECT	@intEmployersID = mapEmployersID
FROM	DataInVWBLife70
WHERE	[mapJobsID] = @intJobsID

/*************************************************************************
	Get Error Code
*************************************************************************/
SELECT	@intErrorCodesID 		= mapErrorCodesID,
		@cErrorTypeDflt 		= ErrorTypeDefault,
		@iInternalReviewDflt 	= InternalReviewDefault,
		@iExternalReviewDflt 	= ExternalReviewDefault

FROM 	mapErrorCodes

WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_br_VWB_ErrorMissingEE'

/*
SET @varErrorType = ISNULL(@varErrorType, ISNULL(@cErrorTypeDflt, ''))
SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))
*/

  

/*************************************************************************
	Get Last RecordID
*************************************************************************/
SELECT 	@intMaxRecordID = MAX(DI.RecordID) 
FROM 	DataInVWBLife70 DI
WHERE 	DI.[mapJobsID] = @intJobsID 

/*
INSERT INTO BAFFInEmployees (mapEmployersID, mapJobsID, mapFileLoadLogID,   
      PersonsID, RecordType, FirstName, MiddleName,   
     LastName, SSN, ErrorFlag)  
SELECT mapEmployersID, mapJobsID, mapFileLoadLogID,
		PC.PersonsID, 'VWB', FirstName, MiddleName,
		LastName, SSN, @intErrorCodesID
FROM	PersonsCampus PC
		INNER JOIN #t t 
			ON t.[PersonsID] = PC.[PersonsID]
WHERE	PC.[mapJobsID] = @intJobsID

		
INSERT INTO ArchiveBAFFInEmployees (mapEmployersID, mapJobsID, mapFileLoadLogID,   
      PersonsID, RecordType, FirstName, MiddleName,   
     LastName, SSN, ErrorFlag)  
SELECT mapEmployersID, mapJobsID, mapFileLoadLogID,
		PC.PersonsID, 'VWB', FirstName, MiddleName,
		LastName, SSN, @intErrorCodesID
FROM	PersonsCampus PC
		INNER JOIN #t t 
			ON t.[PersonsID] = PC.[PersonsID]
WHERE	PC.[mapJobsID] = @intJobsID

*/
INSERT INTO DataInVWBLife70
(
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	PersonsID,
	SubscriberMapperID,
	IsSubscriber,
	PersonsMapperID,
	DependentsMapperID,
	MapperID,
	SocialSecurityNumber,
	LastName,
	FirstName,
	MiddleInitial,
	DeductionAmount,
	TransactionType,
	Filler7,
	ProductTypePlanCode,
	Filler9,
	ClientGroupNumber,
	DivisionNumber,
	Filler12,
	EffectiveDate,
	Filler14,
	ProductBAFFCode,
	OptionBAFFCode,
	CoverageLevelBAFFCode,
	AdditionalInformation,
	CampusProductsID,
	CampusOptionsID,
	CampuseeCoverageLevelsID,
	DeductionAmt,
	ProcessOrder,
	IncludeInFile,
	ArchiveData,
	ErrorFlag,
	ActionFlag 
)

SELECT
	@intEmployersID, 			 	--mapEmployersID
	@intJobsID,						--mapJobsID
	@intLogLoadID,					--mapFileLoadLogID
	NULL,							--PersonsID
	NULL,							--SubscriberMapperID
	NULL,							--IsSubscriber
	NULL,							--PersonsMapperID
	NULL,							--DependentsMapperID
	NULL,							--MapperID
	PC.[SSN],						--SocialSecurityNumber
	PC.[LastName],					--LastName
	PC.[FirstName],					--FirstName
	LEFT(PC.[MiddleName],1),		--MiddleInitial
	0,								--DeductionAmount
	'U',							--TransactionType
	NULL,							--Filler7
	t.[ProductsID],					--ProductTypePlanCode
	NULL,							--Filler9
	NULL,							--ClientGroupNumber
	NULL,							--DivisionNumber
	NULL,							--Filler12
	Convert(varchar,getdate(),101),	--EffectiveDate
	NULL,							--Filler14
	PROD.[EmployerKey],				--ProductBAFFCode
	OPT.[EmployerKey],				--OptionBAFFCode
	NULL,							--CoverageLevelBAFFCode
	NULL,							--AdditionalInformation
	t.[ProductsID],					--CampusProductsID
	t.[OptionsID],					--CampusProductsID
	NULL,							--CampuseeCoverageLevelsID
	0,								--DeductionAmt
	1,								--ProcessOrder
	1,								--IncludeInFile
	1,								--ArchiveData
	@intErrorCodesID,				--ErrorFlag
	NULL							--ActionFlag
FROM	PersonsCampus PC
		INNER JOIN #t t 
			ON 		t.[PersonsID] 	= 	PC.[PersonsID]
		INNER JOIN camProducts PROD
			ON		PROD.[EmployersID]	=	PC.[EmployersID]
			AND		PROD.[ProductsID]	=	t.[ProductsID]
		INNER JOIN camOptions OPT
			ON		OPT.[EmployersID]	=	PC.[EmployersID]
			AND		OPT.[OptionsID]		=	t.[OptionsID]
WHERE	PC.[mapJobsID] = @intJobsID



INSERT INTO ArchiveDataInVWBLife70
(
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	RecordID,
	PersonsID,
	SubscriberMapperID,
	IsSubscriber,
	PersonsMapperID,
	DependentsMapperID,
	MapperID,
	SocialSecurityNumber,
	LastName,
	FirstName,
	MiddleInitial,
	DeductionAmount,
	TransactionType,
	Filler7,
	ProductTypePlanCode,
	Filler9,
	ClientGroupNumber,
	DivisionNumber,
	Filler12,
	EffectiveDate,
	Filler14,
	ProductBAFFCode,
	OptionBAFFCode,
	CoverageLevelBAFFCode,
	AdditionalInformation,
	CampusProductsID,
	CampusOptionsID,
	CampuseeCoverageLevelsID,
	DeductionAmt,
	ProcessOrder,
	IncludeInFile,
	ArchiveData,
	ErrorFlag,
	ActionFlag 
)

SELECT
	@intEmployersID, 			 	--mapEmployersID
	@intJobsID,						--mapJobsID
	@intLogLoadID,					--mapFileLoadLogID
	t.[RecordID] + @intMaxRecordID,	--RecordID
	NULL,							--PersonsID
	NULL,							--SubscriberMapperID
	NULL,							--IsSubscriber
	NULL,							--PersonsMapperID
	NULL,							--DependentsMapperID
	NULL,							--MapperID
	PC.[SSN],						--SocialSecurityNumber
	PC.[LastName],					--LastName
	PC.[FirstName],					--FirstName
	LEFT(PC.[MiddleName],1),		--MiddleInitial
	0,								--DeductionAmount
	'U',							--TransactionType
	NULL,							--Filler7
	t.[ProductsID],					--ProductTypePlanCode
	NULL,							--Filler9
	NULL,							--ClientGroupNumber
	NULL,							--DivisionNumber
	NULL,							--Filler12
	Convert(varchar,getdate(),101),	--EffectiveDate
	NULL,							--Filler14
	PROD.[EmployerKey],				--ProductBAFFCode
	OPT.[EmployerKey],				--OptionBAFFCode
	NULL,							--CoverageLevelBAFFCode
	NULL,							--AdditionalInformation
	t.[ProductsID],					--CampusProductsID
	t.[OptionsID],					--CampusProductsID
	NULL,							--CampuseeCoverageLevelsID
	0,								--DeductionAmt
	1,								--ProcessOrder
	1,								--IncludeInFile
	1,								--ArchiveData
	@intErrorCodesID,				--ErrorFlag
	NULL							--ActionFlag
FROM	PersonsCampus PC
		INNER JOIN #t t 
			ON 		t.[PersonsID] 	= 	PC.[PersonsID]
		INNER JOIN camProducts PROD
			ON		PROD.[EmployersID]	=	PC.[EmployersID]
			AND		PROD.[ProductsID]	=	t.[ProductsID]
		INNER JOIN camOptions OPT
			ON		OPT.[EmployersID]	=	PC.[EmployersID]
			AND		OPT.[OptionsID]		=	t.[OptionsID]
WHERE	PC.[mapJobsID] = @intJobsID


INSERT INTO mapErrors
	(
	mapJobsID,
	mapErrorCodesID,
	RecordID,
	ColumnName,
	TableName,
	CampusData,
	ErrorType,
	InternalReview,
	ExternalReview
	)
SELECT 	@intJobsID,
		@intErrorCodesID,
		@intMaxRecordID + t.RecordID,
		'ProductBAFFCode',
		'DataInVWBLife70',
		PROD.[EmployerKey],
		'E',
		0,
		1
FROM	PersonsCampus PC
		INNER JOIN #t t 
			ON 		t.[PersonsID] 		= 	PC.[PersonsID]
		INNER JOIN camProducts PROD
			ON		PROD.[EmployersID]	=	PC.[EmployersID]
			AND		PROD.[ProductsID]	=	t.[ProductsID]
		INNER JOIN camOptions OPT
			ON		OPT.[EmployersID]	=	PC.[EmployersID]
			AND		OPT.[OptionsID]		=	t.[OptionsID]
WHERE	PC.[mapJobsID] = @intJobsID




ExitBR:

DROP TABLE #t


RETURN 


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Executing ' + @varSPName
			WHEN 2 THEN 'Error There was a problem at the conclusion of this stored procedure'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
