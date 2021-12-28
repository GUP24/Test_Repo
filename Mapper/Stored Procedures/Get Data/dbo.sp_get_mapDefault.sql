CREATE PROCEDURE stage.sp_get_mapDefault
								(
								@varKeyID 		as varchar(255), 
								@varValue	 	as varchar(255) OUTPUT
								)

AS


/******************************************************************
Purpose :	This Proc will Lookup the Value in the Table and Return the Error

Inputs  :   varKeyID = The Key to Lookup
			varValue = The Return Value
		
Returns :   None

Authors	:	Christopher Richards		6/7/2002

History:	

Notes:		
				
Sample:

DECLARE	@varValue	varchar(255)

exec 	dbo.sp_get_mapDefault 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


--Make sure the var is Empty
SET		@varValue = NULL


IF EXISTS 
			(
			SELECT 	Value
			FROM	mapDefaults
			WHERE	KeyID = @varKeyID
			)
	BEGIN
	
	SELECT	@varValue = Value
	FROM	mapDefaults
	WHERE	KeyID = @varKeyID
	
	END
ELSE
	BEGIN
	
	SET		@intError = 2
	GOTO	ERRORHANDLER

	END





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
			WHEN 1 THEN 'There was an Error Getting the Default from mapDefaults'
			WHEN 2 THEN 'The Key Value ' + @varKeyID + ' Does not exist in the mapDefaults Table'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
