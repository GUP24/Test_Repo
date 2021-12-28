CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapJobVBGroup
(
	@mapJobVBGroupID int,
	@mapJobID int,
	@GroupID varchar(20),
	@GroupDescription varchar(255),
	@ConversionValue varchar(100),
	@Active bit,
	@DataChangeDate datetime,
	@AuditLogonID varchar(50)
)

AS

/******************************************************************
Purpose :	This Proc will Insert/Update the mapJobVBGroup dest table
			when MCC syncs data between environments
			
Inputs  :   mapJobVBGroupID
			mapJobID
			GroupID
			GroupDescription
			ConversionValue
			Active
			DataChangeDate
			AuditLogonID
			
Returns :   None

Authors	:	Jeremy Gannaway		02/05/2012

History	:	

Notes	:	

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

IF EXISTS (SELECT mapJobVBGroupID FROM mapJobVBGroup WHERE mapJobID = @mapJobID AND GroupID = @GroupID)
BEGIN	--Update
	
	UPDATE mapJobVBGroup
	SET GroupDescription = @GroupDescription,
		ConversionValue = @ConversionValue,
		Active = @Active,
		DataChangeDate = @DataChangeDate,
		AuditLogonID = @AuditLogonID
	WHERE mapJobID = @mapJobID 
		AND GroupID = @GroupID
		
END
ELSE	--Insert
BEGIN

	INSERT INTO mapJobVBGroup (		
		 mapJobID
		,GroupID
		,GroupDescription
		,ConversionValue
		,Active
		,DataChangeDate
		,AuditLogonID
	)
	VALUES (
		 @mapJobID
		,@GroupID
		,@GroupDescription
		,@ConversionValue
		,@Active
		,@DataChangeDate
		,@AuditLogonID
	)
	
END

IF @@ERROR != 0 
	BEGIN
		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 'Error There was a problem inserting/updating the data'			

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
