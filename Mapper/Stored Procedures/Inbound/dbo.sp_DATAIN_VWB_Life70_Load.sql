create procedure stage.sp_DATAIN_VWB_Life70_Load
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

Authors	:	Richard W Collins		05/25/2006		TD #1365 (BAEDI) and ITG #37427

History:	

Notes:		

Sample:

DECLARE		@intEmployersID		int
DECLARE		@intJobsID			int
DECLARE		@intLogLoadID		int

SET 		@intEmployersID		= 92
SET			@intJobsID 			= 905
SET			@intLogLoadID 		= -1


exec 		sp_DATAIN_VWB_Life70_Load 	@intEmployersID, @intJobsID
*******************************************************************/

SET NOCOUNT ON

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	DECLARE	@intLogLoadID	int
	
	SET @intEmployersID = 	92
	SET @intJobsID = 		905
	SET	@intLogLoadID		= -1
*/

DECLARE	@intError			int

DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)
DECLARE @varLogMsg			varchar(200)
DECLARE @varStoredProc		varchar(50)



SET @varStoredProc = 'sp_DATAIN_VWB_Life70_Load'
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

SET @varLogMsg = 'Add Dahses to SocialSecurityNumber in DataInVWBLife70'

UPDATE	DI
SET		[SocialSecurityNumber] = LEFT([SocialSecurityNumber], 3) + '-' + SUBSTRING([SocialSecurityNumber], 4, 2) + '-' + RIGHT([SocialSecurityNumber], 4)
FROM	DataInVWBLife70 AS DI
WHERE	DI.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


SET @varLogMsg = 'Save ProductTypePlanCode as ProductBAFFCode in DataInVWBLife70'

UPDATE	DI
SET		[ProductBAFFCode] = DI.[ProductTypePlanCode]
FROM	DataInVWBLife70 AS DI
WHERE	DI.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


SET @varLogMsg = 'Move Valid DeductionAmounts to numeric field'

UPDATE	DI
SET		[DeductionAmt] = Cast(DI.[DeductionAmount] as Decimal(18,2))
FROM	DataInVWBLife70 AS DI
WHERE	DI.[mapJobsID] = @intJobsID
AND		ISNumeric(DI.[DeductionAmount]) = 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

/************************************************************
		Insert new Employee Data for BAFFInEmployeeCoverage
************************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping @intEmployersID, @intJobsID, @intLogLoadID, 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

/************************************************************
		Delete Employee Data from BAFFInEmployees where no 
		record exists in the DataInVWBLife70 table
************************************************************/
SET @varLogMsg = 'Delete Employee Data from BAFFInEmployees where no record exists in DataInVWBLife70'

DELETE 
FROM 	BAFFInEmployees
WHERE	[mapJobsID] = @intJobsID
AND		[SSN] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	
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
