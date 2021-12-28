CREATE PROCEDURE stage.sp_dp_GetDataProcessorCommandSteps
								(
									@intDataProcessorProgramID	as int 	
								)
AS
/******************************************************************
Purpose :	This Procedure will return the mapDataProcessor Command records for a given JobType
			
Inputs  :   @intDataProcessorProgramID - Data Processor Program ID
					
Returns :   
Authors	:	Richard W Collins		2/24/2006
History:	
			
Notes:		
Sample:
DECLARE 	@intDataProcessorProgramID		int
SET			@intDataProcessorProgramID		=	1
exec 		sp_dp_GetDataProcessorCommandSteps	@intDataProcessorProgramID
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
	DECLARE 	@intDataProcessorProgramID		int
	SET			@intDataProcessorProgramID		=	1
	
*/
SET NOCOUNT ON
SELECT 	DataProcessorCommandType, ProcessOrder, DataProcessorCommand, DestEnvironment, mapDataProcessorID
FROM	mapDataProcessor mdp
WHERE	mapDataProcessorProgramID = @intDataProcessorProgramID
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
			WHEN 1 THEN 'Error There was a Problem querying the mapDataProcessor table'
		END
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)
	RETURN

go
dba.stagetodbo
go
