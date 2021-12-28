CREATE PROCEDURE stage.sp_dp_GetDataProcessorProgramSteps
								(
									@intJobType	as int 	
								)
AS
/******************************************************************
Purpose :	This Procedure will return the mapDataProcessorProgram records for a given JobType
			
Inputs  :   @intJobType - Job Type ID
					
Returns :   
Authors	:	Richard W Collins		2/24/2006
History:	
			
Notes:		
Sample:
DECLARE 	@intJobType		int
SET			@intJobType		=	1
exec 		sp_dp_GetDataProcessorProgramSteps	@intJobType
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
	DECLARE 	@intJobType		int
	SET			@intJobType		=	1
	
*/
SET NOCOUNT ON
SELECT 	mapDataProcessorProgramID 
FROM	mapDataProcessorProgram mdpp
WHERE	mapJobsTypeID = @intJobType
AND		Active = 1
ORDER BY
		ProcessOrder ASC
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
			WHEN 1 THEN 'Error There was a Problem querying the mapDataProcessorProgram table'
		END
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)
	RETURN

go
dba.stagetodbo
go
