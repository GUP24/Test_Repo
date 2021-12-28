CREATE PROCEDURE stage.sp_mcc_SaveUser	(	
						@intLoginID 		int,
						@varUserName		varchar(50),
						@varFirstname		varchar(50),
						@varLastname		varchar(50),
						@varWindowsID		varchar(50),
						@varEmailAddress	varchar(255),
						@varPassword		varchar(1000),
						@intChangePassword	int,
						@varPGPKey		varchar(50),
						@intActive		int,
						@intAdminLevel		int
					)

AS


/******************************************************************

Returns:	 1 --> Success
		-1 --> UserName already exists
		-2 --> WindowsID already exists
		-3 --> Other error

History:	Nathan Johnson		11/3/2004	Created

*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError	int
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)


-- Error if UserName already exists for another record
if exists (select mccLoginID from mccLogin where UserName = @varUserName and mccLoginID != @intLoginID )
	return -1

-- Error if WindowsID already exists for another record
if exists (select mccLoginID from mccLogin where WindowsID = @varWindowsID and mccLoginID != @intLoginID and IsNull(@varWindowsID, '') != '')
	return -2

-- See if record already exits 
if exists (select mccLoginID from mccLogin where mccLoginID = @intLoginID)
	update 	mccLogin
	set	UserName 	= @varUserName,
		Firstname	= @varFirstname,
		Lastname	= @varLastname,
		WindowsID	= @varWindowsID,
		EmailAddress	= @varEmailAddress,
		Password	= @varPassword,
		ChangePassword	= @intChangePassword,
		PGPKey		= @varPGPKey,
		Active		= @intActive,
		AdminLevel	= @intAdminLevel
	where 	mccLoginID	= @intLoginID
else
	insert into mccLogin 	(
		mccLoginID,
		UserName,
		Firstname,
		Lastname,
		WindowsID,
		EmailAddress,
		Password,
		ChangePassword,
		PGPKey,
		Active,
		AdminLevel
	)
	values (
		@intLoginID,
		@varUserName,
		@varFirstname,
		@varLastname,
		@varWindowsID,
		@varEmailAddress,
		@varPassword,
		@intChangePassword,
		@varPGPKey,
		@intActive,
		@intAdminLevel
	)
	

IF @@ERROR != 0 
	BEGIN
	SET 	@intError = 1
	GOTO	ERRORHANDLER
	END

RETURN 1

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Inserting or Updating to mccLogin'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN -3

go
dba.stagetodbo
go
