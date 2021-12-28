CREATE PROCEDURE stage.sp_dp_InterfaceForJobType
								(
								@intEmployersID		as int,
								@intJobsID			as int,
								@intJobType 		as int,
								@varInterfaceName  	as varchar(255) OUTPUT
								)
AS
/******************************************************************
Purpose :	This Procedure will return the Interface SP Name for a given JobType
Inputs  :   EmployersID
			JobID
			JobType
		
Returns :   Interface Stored procedure name to start inteface
Authors	:	Richard W Collins		2/24/2006
History:	
			
Notes:		
Sample:
DECLARE 	@intEmployersID		int
DECLARE 	@intJobsID			int
DECLARE 	@intJobType			int
DECLARE 	@varInterfaceName	varchar(255)
SET			@intEmployersID	=	xx
SET			@intJobsID		=	xxx
SET			@intJobType		=	1
exec 		sp_dp_InterfaceForJobType	@intJobType, @varInterfaceName
print  		@varInterfaceName
*******************************************************************/
DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE @varStartUp				varchar(250)
DECLARE @varSQL					varchar(1000)
DECLARE @varSPName				varchar(500)
DECLARE		@intTestMode						int
DECLARE		@intNextYearMode					int
DECLARE		@intTrackChanges					int
DECLARE		@intAuditMode						int
DECLARE		@intLoadLogID						int
/*
	DECLARE 	@intEmployersID		int
	DECLARE 	@intJobsID			int
	DECLARE 	@intJobType			int
	DECLARE 	@varInterfaceName	varchar(255)
	
	SET 		@intEmployersID 	= xx
	SET 		@intJobsID 			= xxx
	SET 		@intJobType 		= 1
	
*/
SET NOCOUNT ON
/********************************************
	Determine which Job-Type specific stored procedure to run based on Job-Type (834, COBRA, etc)
********************************************/
IF ISNULL(@intJobType,0) != 0
	BEGIN
		-- Job Type Defined, return the JobType Stored procedure to be executed
		SELECT 	@varInterfaceName = JobTypeProcedure
		FROM	mapJobsType 
		WHERE	mapJobsTypeID = @intJobType
	END
ELSE
	BEGIN
		-- If the Job-Type is undefined Run the Stored procedure defined in the Registry Key sp_StartUp
		exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'sp_JobLogic', @varInterfaceName OUTPUT
	END
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END	
	
RETURN
ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)


	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem getting the Start-up Stored Procedure Name'
		END
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)
	RETURN

go
dba.stagetodbo
go
