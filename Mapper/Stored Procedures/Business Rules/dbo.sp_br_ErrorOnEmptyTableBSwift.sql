SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE [STAGE].[sp_br_ErrorOnEmptyTableBSwift] 
	(
		@intEmployersID		as 	int,
		@intJobsID 		as 	int
	)
	
AS

/******************************************************************
Purpose :   	This SP will raise an error if there are no records
		returned from the SQL.

Inputs  :   	mapEmployersID, mapJobID, mapTableID		
		
Returns :   	None	

Authors :	Gopala		Created		08/13/2013
*******************************************************************/


SET NOCOUNT ON

DECLARE @iErrNo 		int

DECLARE @iCurrentStatus int
DECLARE @iNewStatus 	int
DECLARE @RetVal 	int

DECLARE @vcMsg 			varchar(1000)


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID		int
	
	SET @intEmployersID 		= 7048
	SET @intJobsID 			= 2994
*/


IF EXISTS(
		SELECT	1 
		FROM	DataIOGenericBSWIFT 
		WHERE	mapJobID = @intJobsID
			AND	mapErrorCode IS NULL
			AND	mapActionCode IS NOT NULL 
	)
	SET @RetVal = 0
ELSE
	SET @RetVal = 1
	

IF @RetVal = 1 
	BEGIN
		SET 	@iErrNo = 1
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_br_ErrorOnEmptyTable :: File is empty.'

			ELSE 'Unknown Error!'
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN


GO


SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

EXEC DBA.STAGETODBO                          
Go