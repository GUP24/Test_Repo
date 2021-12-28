CREATE PROCEDURE stage.sp_get_EmailAccountInfo
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)

AS


/******************************************************************
Purpose :	This Proc will return the EDI email account's username and password
			stored in the mapserveraddresses table

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui	07/25/2002	Created

History:	Hung Bui	07/25/2002	Created

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID = 49
SET @intJobsID = 12

EXEC 	sp_get_EmailAccountInfo @intEmployersID, @intJobsID
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


SELECT	UserName,
		Password
		
FROM	mapServerAddresses

WHERE	mapServerAddressesID = 88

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
			WHEN 1 THEN 'Error There was a Problem getting EDI email account information.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
