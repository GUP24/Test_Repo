CREATE PROCEDURE stage.sp_mcc_GetAvailableFunctions
								(	
									@intLoginID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the Delta Dental Files


Inputs  :   EmployersID
			JobID
		
Returns :   0 		- Fail
			LoginID - Success
			-1 		- Password Change Required

Authors	:	Christopher Richards		9/18/2002

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/*************************************************
Verify the User Exists in the Database
*************************************************/
SELECT	O.*
FROM	mccOption O
WHERE	AllAccess = 1

UNION

SELECT	O.*
FROM	mccOption O
		INNER JOIN mccLoginOption L ON O.mccOptionID = L.mccOptionID
WHERE	L.mccLoginID = @intLoginID
ORDER BY ViewOrder


IF @@ERROR != 0 
	BEGIN
	SET 	@intError = 1
	GOTO	ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
