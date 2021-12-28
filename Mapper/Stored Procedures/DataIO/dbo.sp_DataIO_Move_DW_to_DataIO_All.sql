create procedure stage.sp_DataIO_Move_DW_to_DataIO_All
							(
								@intClientID		int,
								@intJobID 			int,
								@intSystemID		int,
								@intDirectionFlag	int
							)


AS


/******************************************************************
Purpose :	This Proc will call the other sp_DataIO_Move_DW_to_DataIO_ stored procedures.

Inputs  :   mapClientID
			mapJobID
			mapSystemID
			mapDirectionFlag			
		
Returns :   None

Authors	:	Jeremy Gannaway			10/27/2010

History:	Jeremy Gannaway			12/27/2011
			-Added a call to sp_DataIO_Move_DW_Coverage_to_DataIO_Member
			 to move data into the DataIOMember table

Notes:

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(2000)
DECLARE	@varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)

DECLARE	@intJobRunLogID		int
DECLARE	@vcRegValue			varchar(255)


SET		@varSPName = 'sp_DataIO_Move_DW_to_DataIO_All'


EXEC	sp_mapGetDBRegValue @intClientID,
							@intJobID,
							'CurrentJobRunLogID',
							@vcRegValue OUTPUT
							
SET		@intJobRunLogID	= @vcRegValue

SET		@varLogMsg = 'Move dw coverage data to DataIO tables'

EXEC	sp_DataIO_Move_DW_Coverage_to_DataIO_Coverage		@intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intDirectionFlag
EXEC	sp_DataIO_Move_DW_Coverage_to_DataIO_Member  		@intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intDirectionFlag

EXEC	sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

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
			WHEN 1 THEN 'Error - There was a problem with sp_DataIO_Move_DW_to_DataIO_Coverage. '
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
