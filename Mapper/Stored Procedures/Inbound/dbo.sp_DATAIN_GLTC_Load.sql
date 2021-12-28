create procedure stage.sp_DATAIN_GLTC_Load
	(	@intEmployersID 	as int,
		@intJobsID 			as int,
		@intLogLoadID		as int
	)
AS

/******************************************************************
Purpose :	This Proc will Load data to DataIn for VWB Life 70 load

Inputs  :   EmployersID
			JobID
			LoadLogID
		
Returns :   None

Authors	:	Gopala					09/17/2007		TD #2422 (BAEDI)

History:	Richard Collins			10/22/2007		TD #2422 (BAEDI)
			Added code to create name from Filler3
			Removed extra archival of DataInGLTC
			Removed archival of ArchiveDataInGLTCHistory -- To be used only for preload change analysis
			

Notes:		

Sample:

DECLARE		@intEmployersID		int
DECLARE		@intJobsID			int
DECLARE		@intLogLoadID		int

SET 		@intEmployersID		= 105
SET			@intJobsID 			= 1094
SET			@intLogLoadID 		= -1


exec 		sp_DATAIN_GLTC_Load 	@intEmployersID, @intJobsID
*******************************************************************/

SET NOCOUNT ON

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	DECLARE	@intLogLoadID	int
	
	SET @intEmployersID = 	105
	SET @intJobsID = 		1094
	SET	@intLogLoadID		= -1
*/

DECLARE	@intError			int

DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)
DECLARE @varLogMsg			varchar(200)
DECLARE @varStoredProc		varchar(50)

DECLARE @intTestMode		int

SET @varStoredProc = 'sp_DATAIN_GLTC_Load'

/************************************************************
		Create Name from Filler3 field
		-- RWC Mods 10/22/2007
************************************************************/

SET @varLogMsg = 'Create Name from Filler3 field'

UPDATE	DI
SET		Filler3 = LEFT(HeaderDate + Filler3,50)
FROM	DataInGLTC DI
WHERE	mapJobsID = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	
/************************************************************
		-- RWC Mods 10/22/2007 END
************************************************************/	

/************************************************************
		Archive data to ArchiveDataInGLTC and ArchiveDataInGLTCHistory
************************************************************/
SELECT  @intTestMode = [TestMode]
FROM	mapJobsPrefs
WHERE	[mapJobsID] = @intJobsID

IF(@intTestMode = 0)
BEGIN
	SET @varLogMsg = 'Archive DataInGLTC to ArchiveDataInGLTC'
	
	DELETE 	
	FROM	ArchiveDataInGLTC
	WHERE	[mapJobsID] = @intJobsID
	

	INSERT	INTO ArchiveDataInGLTC
	SELECT	*
	FROM 	DataInGLTC
	WHERE	[mapJobsID] = @intJobsID
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


/*

	-- RWC Mods 10/22/2007
	-- Removed ArchiveDataInGLTCHistory archive since it should be used for
	-- preload change analysis 
	
	SET @varLogMsg = 'Archive DataInGLTC to ArchiveDataInGLTCHistory'

	INSERT	INTO ArchiveDataInGLTCHistory
	SELECT	*
	FROM 	DataInGLTC
	WHERE	[mapJobsID] = @intJobsID
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
	-- RWC Mods 10/22/2007  END
	

*/
END




/************************************************************
		Delete Employee Data from BAFFInEmployeeCoverage
************************************************************/
SET @varLogMsg = 'Delete Employee Data from BAFFInEmployeeCoverage'

DELETE 
FROM 	BAFFInEmployeeCoverage
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

/************************************************************
		Delete Employee Data from BAFFInEmployees
************************************************************/
SET @varLogMsg = 'Delete Employee Data from BAFFInEmployees'

DELETE 
FROM 	BAFFInEmployees
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


/************************************************************
		Business Rules
************************************************************/

SET @varLogMsg = 'Update all records with header date from the header'

DECLARE @varHeaderDate		varchar(25)
SELECT @varHeaderDate = ISNULL(HeaderDate,'')
FROM	DataInGLTC AS DI
WHERE	DI.[mapJobsID] = @intJobsID
AND		DI.[SSN] like 'GLTC%'


UPDATE	DI
SET		[HeaderDate] = @varHeaderDate
FROM	DataInGLTC AS DI
WHERE	DI.[mapJobsID] = @intJobsID
AND		DI.[SSN] not like 'GLTC%'
AND		@varHeaderDate <> ''
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

DELETE
FROM	DataInGLTC 
WHERE	[mapJobsID] = @intJobsID
AND		[SSN] like 'GLTC%'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

SET @varLogMsg = 'Zero Pad SSN when less than 9 digits in DataInGLTC'

UPDATE	DI
SET		[SSN] = REPLICATE('0',9 - LEN([SSN])) + SSN
FROM	DataInGLTC AS DI
WHERE	DI.[mapJobsID] = @intJobsID
AND		LEN(DI.SSN) < 9
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	



SET @varLogMsg = 'Add Dashes to SSN in DataInGLTC'

UPDATE	DI
SET		[SSN] = LEFT([SSN], 3) + '-' + SUBSTRING([SSN], 4, 2) + '-' + RIGHT([SSN], 4)
FROM	DataInGLTC AS DI
WHERE	DI.[mapJobsID] = @intJobsID
AND		LEN(DI.SSN) = 9
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


/*
SET @varLogMsg = 'Trim Double quote from EmployeeLastName field in DataInGLTC'

UPDATE	DI
SET		[EmployeeLastName] = RIGHT(EmployeeLastName,LEN(EmployeeLastName)-1)
FROM	DataInGLTC AS DI
WHERE	DI.[mapJobsID] = @intJobsID
AND		LEN([EmployeeLastName]) > 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


SET @varLogMsg = 'Trim Double quote from EmployeeFirstName field in DataInGLTC'

UPDATE	DI
SET		[EmployeeFirstName] = LEFT(EmployeeFirstName,LEN(EmployeeFirstName)-1)
FROM	DataInGLTC AS DI
WHERE	DI.[mapJobsID] = @intJobsID
AND		LEN([EmployeeFirstName]) > 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
*/

/************************************************************
		Format Amount
************************************************************/
/*
SET @varLogMsg = 'Format Deduction Amount field in Life70 - Remove decimal'

UPDATE	DI
SET 	PayPeriodCost = REPLACE(PayPeriodCost,'.','')
FROM	DataInGLTC DI
WHERE	DI.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
*/
/************************************************************
		Remove trailing zeros from Deduction Amount Field in life70
************************************************************/
/*
SET @varLogMsg = 'Remove trailing zeros from Deduction Amount Field in life70'

UPDATE	DI
SET 	PayPeriodCost = LEFT(PayPeriodCost,LEN(PayPeriodCost)-2)
FROM	DataInGLTC DI
WHERE	DI.[mapJobsID] = @intJobsID
AND		LEN(PayPeriodCost) > 2
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
*/	
	
/************************************************************
		Remove 00.00 from Deduction Amount 
************************************************************/
/*
SET @varLogMsg = 'Remove 00.00 from Deduction Amount in Life 70 record'

UPDATE	DI
SET		PayPeriodCost = '0000'
FROM	DataInGLTC DI
WHERE	DI.[mapJobsID] = @intJobsID
AND		DI.[PayPeriodCost] = '00.00'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
*/
	
/************************************************************
		Finalize Add Leading Zeros
************************************************************/
SET @varLogMsg = 'Finalize Add Leading Zeros in Life70'

UPDATE	DI
SET 	PayPeriodCost = REPLICATE('0',5-Len([PayPeriodCost])) + [PayPeriodCost]
FROM	DataInGLTC DI
WHERE	DI.[mapJobsID] = @intJobsID
AND 	Len(Cast(PayPeriodCost as varchar)) < 5
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

/************************************************************
		Insert ProductsID 
************************************************************/
SET @varLogMsg = 'Insert Products and Options IDs'

UPDATE	DI
SET 	CampusProductsID = PROD.ProductsID
FROM	DataInGLTC DI
		INNER JOIN PersonsCampus P
			ON	P.mapJobsID = DI.mapJobsID
			AND	P.SSN = DI.SSN
		INNER JOIN	carGLTC	c
			ON	c.[mapJobsID] 			=	DI.[mapJobsID]
		INNER JOIN camProducts PROD
			ON	PROD.EmployersID = DI.mapEmployersID
			AND	PROD.EmployerKey = c.ProductBAFFCode

WHERE	DI.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

	
/************************************************************
		Insert  Employee Data for BAFFInEmployees 
		and BAFFInEmployeeCoverage
************************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping @intEmployersID, @intJobsID, @intLogLoadID, 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

/************************************************************
		Delete Employee Data from BAFFInEmployees where no 
		record exists in Campus
************************************************************/
SET @varLogMsg = 'Delete Employee Data from BAFFInEmployees where no record exists in DataInGLTC'
/*
DELETE 
FROM 	BAFFInEmployees
WHERE	[mapJobsID] = @intJobsID
AND		[PersonsID] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
*/	
/************************************************************
		Delete Employee Coverage Data from ArchiveBAFFInEmployeeCoverage
************************************************************/
SET @varLogMsg = 'Delete Employee Coverage Data from ArchiveBAFFInEmployeeCoverage'

DELETE 
FROM 	ArchiveBAFFInEmployeeCoverage
WHERE	[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


/************************************************************
		Archive data to ArchiveBAFFInEmployeeCoverage
************************************************************/
SET @varLogMsg = 'Archive EmployeeCoverage Data from ArchiveBAFFInEmployeeCoverage'

INSERT	INTO ArchiveBAFFInEmployeeCoverage
SELECT	*
FROM 	BAFFInEmployeeCoverage
WHERE	[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


/************************************************************
		Archive data to ArchiveDataInGLTC
		-- RWC Mods 10/22/07
		-- Removed extra Archival 
************************************************************/
/*
SET @varLogMsg = 'Archive Data to ArchiveDataInGLTC'

INSERT	INTO ArchiveDataInGLTC
SELECT	*
FROM 	DataInGLTC
WHERE	[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

*/

/************************************************************
		-- RWC Mods 10/22/07 END
		-- Removed extra Archival 
************************************************************/




RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Deleting the BAFFInEmployeeCoverage Table.'
			WHEN 2 THEN 'Error There was a Problem Inserting data into the BAFFInEmployeeCoverage Table.'
			WHEN 3 THEN 'Error There was a Problem Deleting the ArchiveBAFFInEmployeeCoverage Table.'
			WHEN 4 THEN 'Error There was a Problem Inserting data into the ArchiveBAFFInEmployeeCoverage Table.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
