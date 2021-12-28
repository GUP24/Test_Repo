CREATE PROCEDURE  stage.eeMapper.[sp_br_Is_Rehire] 
	(
		@iPersonID 					int,
		@RetVal						int		OUTPUT
	)
	
AS

/******************************************************************
Purpose :   This will check if a person is a rehire or not

Inputs  :   iPersonID		PersonsID in PersonsCampus
							CampusPersonsID in Persons50
		
Returns :   RetVal	
				0	==	NO	Not a rehire
				1	==	YES	Is a rehire

Authors :	Thuy Bui	Created		01/26/2005
*******************************************************************/



SET NOCOUNT ON

DECLARE @iErrNo 		int

DECLARE @iCurrentStatus int
DECLARE @iNewStatus 	int

DECLARE @vcMsg 			varchar(1000)


SET @RetVal = 0


SELECT	@iCurrentStatus = [eePersonStatusID]
FROM	PersonsCampus
WHERE	[PersonsID] = @iPersonID


IF @@ERROR != 0 
	BEGIN
		SET 	@iErrNo = 1
		GOTO 	ERRORHANDLER
	END


SELECT	@iNewStatus = [eePersonStatusID]
FROM	Persons50
WHERE	[CampusPersonsID] = @iPersonID


IF @@ERROR != 0 
	BEGIN
		SET 	@iErrNo = 2
		GOTO 	ERRORHANDLER
	END


IF	(
		(@iNewStatus = 14) AND
		(@iCurrentStatus IN (1, 3, 5, 9, 13, 15, 16))
	)
	SET @RetVal = 1
	
	
IF @@ERROR != 0 
	BEGIN
		SET 	@iErrNo = 3
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_br_Is_Rehire :: Problem getting Current Status.'

			WHEN 2 THEN 'sp_br_Is_Rehire :: Problem getting NewStatus.'
			
			WHEN 3 THEN 'sp_br_Is_Rehire :: Problem setting return value.'
			
			ELSE 'Unknown Error!'
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN



go
dba.stagetodbo
go
