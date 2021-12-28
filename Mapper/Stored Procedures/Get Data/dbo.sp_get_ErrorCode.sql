CREATE PROCEDURE stage.sp_get_ErrorCode
								(
								@intmapJobsID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will get the ErrorCode associated with the latest failed job

Inputs  :   JobID		-	intmapJobsID

		
Returns :   None

Authors	:	Richard W Collins		04/19/2005

History:	Richard W Collins		04/19/2005		Created
		

Notes:		

Sample:
DECLARE 	@varEC as varchar(20)

exec 		sp_get_ErrorCode	xxx, @varEC
*******************************************************************/

--DECLARE	@intErrorCode		int
  
DECLARE @intError  int  
  
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50)  
/*
DECLARE	@intmapJobsID	as int

SELECT	@intmapJobsID	= xxx
		
*/

SELECT	TOP 1
		Cast(ISNULL(JL.[ErrorCode], 0) as int) as COMErrorCode
FROM	mapJobsLog AS JL
WHERE	JL.[mapJobsID] = @intmapJobsID
AND		(JL.[ErrorCode] IS NOT NULL
OR 		JL.[ErrorDescription] IS NOT NULL)
AND		CONVERT(varchar, JL.[DataChangeDate], 101) = CONVERT(varchar, GETDATE(), 101)
ORDER BY
		JL.mapJobsLogID DESC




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
			WHEN 1 THEN 'Error There was a problem querying the mapJobsLog for the error code'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
