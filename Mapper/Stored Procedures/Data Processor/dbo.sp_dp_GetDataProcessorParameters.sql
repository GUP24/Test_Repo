CREATE PROCEDURE stage.sp_dp_GetDataProcessorParameters
								(
									@varDataProcessorCommand	as varchar(255) 	
								)
AS
/******************************************************************
Purpose :	This Procedure will return the mapDataProcessor Parameters for a given DataProcessorCommand (Stored procedure name in this context)
			
Inputs  :   @varDataProcessorCommand - "Stored procedure Name"
					
Returns :   
Authors	:	Richard W Collins		2/24/2006
History:	
			
Notes:		
Sample:
DECLARE 	@varDataProcessorCommand		varchar(255)
SET			@varDataProcessorCommand		=	'sp_dp_DataMover_camTables'
exec 		sp_dp_GetDataProcessorParameters	@varDataProcessorCommand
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
DECLARE 	@varDataProcessorCommand		varchar(255)
SET			@varDataProcessorCommand		=	'sp_dp_DataMover_camTables'
	
*/
SET NOCOUNT ON
SELECT 	Parameter, Direction, ParameterType, DataProcessorParameter
FROM	mapDataProcessorParameters
WHERE 	Active = 1
AND 	DataProcessorCommand = @varDataProcessorCommand
ORDER BY
		ParameterOrder ASC
		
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
			WHEN 1 THEN 'Error There was a Problem querying the mapDataProcessorParameters table'
		END
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)
	RETURN

go
dba.stagetodbo
go
