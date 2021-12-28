CREATE PROCEDURE stage.sp_mcc_VerifyLogin_Desktop
							(	
								@vcWindowsID		as varchar(50),
								@intDeskTopLevel	int				OUTPUT
							)

AS


/******************************************************************
Purpose :	This Proc will check to see if the user is allow to use
			the Mapper Command Center desk top version


Inputs  :   vcWindowsID
		
Returns :   @intDeskTopLevel
			0 		- 	Fail, indicates an invalid user. Cannot use the application.
			-1 		- 	Success, indicates a valid user but with limited capabilities.
			>=1 	- 	Success & Level usage value, indicates a super user w/ all capabilities.

Authors	:	Thuy Bui	12/08/2004

History:	

Notes:		

Sample:

exec 	sp_mcc_VerifyLogin_Desktop 'DOMAIN\username'
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@intLoginID		int
DECLARE	@intDeskTop		int				

/*
DECLARE	@vcWindowsID		as varchar(50)
DECLARE	@intDeskTopLevel	int				

SET		@vcWindowsID		= 	'DOMAIN\username'
SET		@intDeskTopLevel	=	0
*/

/*************************************************
Verify the User Exists in the Database
*************************************************/
SELECT	@intLoginID 		= 	mccLoginID,
		@intDeskTop			= 	DeskTop,
		@intDeskTopLevel	= 	DeskTopLevel
FROM	mccLogin
WHERE	WindowsID 	= 	@vcWindowsID


-- If user is not exist in the DB, the login id would be zero
SET	@intLoginID 	= ISNULL(@intLoginID, 0)

-- Invalid user
IF	@intLoginID = 0
	BEGIN
		-- Set all codes to zero
		SET	@intDeskTop 		= 	0
		SET	@intDeskTopLevel 	= 	0
	END
-- Login id exists
ELSE
	BEGIN
		-- If values not set then initialized to zero, invalid user
		SET @intDeskTop 		= 	ISNULL(@intDeskTop, 0)
	
		IF	@intDeskTop = 0
			BEGIN
				SET	@intDeskTopLevel 	= 	0
			END
		ELSE
			BEGIN
				SET @intDeskTopLevel 	= 	ISNULL(@intDeskTopLevel, 0)
				
				IF	@intDeskTopLevel = 0
					SET	@intDeskTopLevel 	= 	-1
			END
	END


/*
PRINT	@intDeskTopLevel
*/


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
			WHEN 1 THEN 'Error There was a Problem extracting desktop logon information.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
