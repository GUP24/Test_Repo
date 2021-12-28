create procedure stage.sp_br_ExternalErrorCode
								(
								@intmapJobsID	as int,
								@intErrorCode	as int,
								@intExternalEmail as int OUTPUT
								)

AS


/******************************************************************
Purpose :	This Proc will detemine if the given ErrorCode / mapJobsID combination is for external
			email or not.  The procedure will first check to see if an error code is defined for 
			a given mapJobsID in the mapJobsEmailErrorCodes table.  If no mapJobsID is defined the 
			error code will be checked against mapJobsID = -1 (Global error codes)
			
Inputs  :   JobID		-	intmapJobsID
			ErrorCode	- 	@intErrorCode
		
Returns :   @intExternalEmail 	= 0 if Internal Email
								= 1 if External Email

Authors	:	Richard W Collins		05/10/2005

History:	Richard W Collins		05/10/2005		Created
		

Notes:		

Sample:
DECLARE 	@intJobsID as int
DECLARE 	@intErrorCode as int
DECLARE 	@intEmailType as int

SET			@intJobsID = -1
SET			@intErrorCode = 18

exec 		sp_br_ExternalErrorCode	@intJobsID, @intErrorCode, @intEmailType OUTPUT

PRINT	(@intEmailType)
*******************************************************************/


  
DECLARE @intError  int  
  
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50)  
/*
DECLARE	@intmapJobsID	as int
DECLARE	@intErrorCode	as int


SET	@intmapJobsID	= -1
SET	@intErrorCode	= 18
		
*/

-- Check to see if a record exists for a Job / Error code combo
IF EXISTS
(
	SELECT	*
	FROM	mapJobsEmailErrorCodes AS MEC
	WHERE	MEC.[mapJobsID] = @intmapJobsID
	AND		MEC.[ErrorCode] = @intErrorCode
)
SET @intExternalEmail = 1
ELSE
	-- Otherwise check for the error code and mapJobsID = -1 (Global)
	BEGIN
		IF EXISTS
		(	
			SELECT	*
			FROM	mapJobsEmailErrorCodes AS MEC
			WHERE	MEC.[mapJobsID] = -1
			AND		MEC.[ErrorCode] = @intErrorCode
		)
		SET @intExternalEmail = 1
		ELSE
		SET	@intExternalEmail = 0
	END

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


RETURN (@intExternalEmail)

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a problem querying the mapJobsEmailErrorCodes for the error code'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
