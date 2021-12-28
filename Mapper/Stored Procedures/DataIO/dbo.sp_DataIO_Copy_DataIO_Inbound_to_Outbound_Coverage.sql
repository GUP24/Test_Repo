create procedure stage.sp_DataIO_Copy_DataIO_Inbound_to_Outbound_Coverage
							(
								@intJobID 				int,
								@intJobRunLogID			int,
								@intDirectionFlagSource	int,
								@intDirectionFlagDest	int
							)


AS


/******************************************************************
Purpose :	This Proc will copy the member coverage DataIO table(s).
			Table(s): DataIOMemberCoverage

Inputs  :   mapJobID
			mapJobRunLogID
			mapDirectionFlag (source)
			mapDirectionFlag (destination)
		
Returns :   None

Authors	:	Bobby Viall			08/19/2010

History:	

Notes:

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(2000)
DECLARE	@varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)

SET		@varSPName = 'sp_DataIO_Copy_DataIO_Inbound_to_Outbound_Coverage'


SET		@varLogMsg = 'Copy the DataIOMemberCoverage table '

SELECT	*
INTO	#tmpDataIOMemberCoverage
FROM	DataIOMemberCoverage
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOMemberCoverage
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest


ALTER TABLE #tmpDataIOMemberCoverage DROP COLUMN mapRecordID

INSERT INTO	DataIOMemberCoverage
SELECT	*
FROM	#tmpDataIOMemberCoverage

DROP TABLE	#tmpDataIOMemberCoverage

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	
	
	

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error - There was a problem copying DataIOMemberCoverage records. '
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
