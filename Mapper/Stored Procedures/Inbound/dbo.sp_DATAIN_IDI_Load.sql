create procedure stage.sp_DATAIN_IDI_Load
	(	@intEmployersID 	as int,
		@intJobsID 			as int,
		@intLogLoadID		as int
	)
AS

/******************************************************************
Purpose :	This Proc will Load data to DataIn for IDI load

Inputs  :   EmployersID
			JobID
			LoadLogID
		
Returns :   None

Authors	:	Gopala					02/05/2008		TD #2836 (BAEDI)

History:	

Notes:		

Sample:

DECLARE		@intEmployersID		int
DECLARE		@intJobsID			int
DECLARE		@intLogLoadID		int

SET 		@intEmployersID		= 111
SET			@intJobsID 			= 1176
SET			@intLogLoadID 		= -1


exec 		sp_DATAIN_IDI_Load 	@intEmployersID, @intJobsID
*******************************************************************/

SET NOCOUNT ON

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	DECLARE	@intLogLoadID	int
	
	SET @intEmployersID = 	111
	SET @intJobsID = 		1176
	SET	@intLogLoadID		= -1
*/

DECLARE	@intError			int

DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)
DECLARE @varLogMsg			varchar(200)
DECLARE @varStoredProc		varchar(50)

DECLARE @intTestMode		int

SET @varStoredProc = 'sp_DATAIN_IDI_Load'

/************************************************************
		Archive data to ArchiveDataInIDIDeduction and ArchiveDataInIDIDeductionHistory
************************************************************/
SELECT  @intTestMode = [TestMode]
FROM	mapJobsPrefs
WHERE	[mapJobsID] = @intJobsID

IF(@intTestMode = 0)
BEGIN
	SET @varLogMsg = 'Archive DataInIDIDeduction to ArchiveDataInGLTC'
	
	DELETE 	
	FROM	ArchiveDataInIDIDeduction
	WHERE	[mapJobsID] = @intJobsID
	

	INSERT	INTO ArchiveDataInIDIDeduction
	SELECT	*
	FROM 	DataInIDIDeduction
	WHERE	[mapJobsID] = @intJobsID
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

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

/************************************************************
		Finalize Add Leading Zeros
************************************************************/
/*
SET @varLogMsg = 'Finalize Add Leading Zeros in Life70'

UPDATE	DI
SET 	PayPeriodCost = REPLICATE('0',5-Len([PayPeriodCost])) + [PayPeriodCost]
FROM	DataInIDIDeduction DI
WHERE	DI.[mapJobsID] = @intJobsID
AND 	Len(Cast(PayPeriodCost as varchar)) < 5
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
*/
/************************************************************
		Insert ProductsID 
************************************************************/
SET @varLogMsg = 'Insert Products and Options IDs'

UPDATE	DI
SET 	CampusProductsID = PROD.ProductsID
FROM	DataInIDIDeduction DI
		INNER JOIN PersonsCampus P
			ON	P.mapJobsID = DI.mapJobsID
			AND	P.SSN = DI.EmployeeSSN
		INNER JOIN	carIDI	c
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
SET @varLogMsg = 'Delete Employee Data from BAFFInEmployees where no record exists in DataInIDIDeduction'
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
SET @varLogMsg = 'Archive Data to ArchiveDataInIDIDeduction'

INSERT	INTO ArchiveDataInIDIDeduction
SELECT	*
FROM 	DataInIDIDeduction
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
