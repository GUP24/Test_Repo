CREATE PROCEDURE  stage.eeMapper.[sp_br_Is_Census_Load] 
	(
		@imapJobID 	int,
		@RetVal		int		OUTPUT
	)
	
AS

/******************************************************************
Purpose :   This will check if a person is a rehire or not

Inputs  :   imapJobID		
		
Returns :   RetVal	
				0	==	NO	Not a Census Load job
				1	==	YES	Is a Census Load job

Authors :	Thuy Bui	Created		01/26/2005
*******************************************************************/


SET NOCOUNT ON

DECLARE @iErrNo 		int

DECLARE @iCurrentStatus int
DECLARE @iNewStatus 	int

DECLARE @vcMsg 			varchar(1000)


/*
DECLARE	@imapJobID 	int,
		@RetVal		int		

SELECT	@imapJobID 	int,
		@RetVal		int		
*/


IF EXISTS(
		SELECT	*
		FROM	mapbusinessrules
		WHERE	mapjobsid = 577
		AND		RuleName like '%census%'
	)
	SET @RetVal = 1
ELSE
	SET @RetVal = 0
	

IF @@ERROR != 0 
	BEGIN
		SET 	@iErrNo = 1
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_br_Is_Census_Load :: Problem getting Current Status.'

			ELSE 'Unknown Error!'
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN



go
dba.stagetodbo
go
