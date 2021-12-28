CREATE PROCEDURE stage.sp_834_DataIO_UpdateCountForSE
								(
								@intClientID as int, 
								@intJobID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will insert the ISA record

Inputs  :   ClientID
			JobID
		
Returns :   None

Authors	:	Bobby Viall			10/06/2010

History	:	

Notes	:

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE	@intSegmentCount	int
DECLARE @numStRecordID		numeric



DECLARE Csr CURSOR FAST_FORWARD FOR

SELECT 	RecordID
FROM    DataIO834ST
WHERE   mapJobID = @intJobID
ORDER BY RecordID

SET NOCOUNT ON

OPEN Csr

FETCH NEXT FROM Csr INTO @numStRecordID

WHILE (@@fetch_status <> -1)
BEGIN
    IF (@@FETCH_STATUS <> -2)

    BEGIN
		EXEC @intSegmentCount = sp_834_DataIO_GetSegmentCountForSE	@intClientID, 
																	@intJobID, 
																	@numStRecordID
		
		UPDATE	DataIO834SE
		SET		SE01_Number_Of_Inc_Segs	= @intSegmentCount
		WHERE	mapJobID				= @intJobID
			AND	STRecordID				= @numStRecordID
    END

    FETCH NEXT FROM Csr INTO @numStRecordID
END

CLOSE Csr

DEALLOCATE Csr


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
			WHEN 1 THEN 'Error: There was a problem inserting the record.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN
GO
Exec DBA.StageToDbo 
GO