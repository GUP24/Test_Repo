CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapJobVBGroupProduct (
	@mapJobVBGroupProductID int,
	@mapJobID int,
	@GroupID varchar(20),
	@GroupDescription varchar (255),
	@GroupConversionValue varchar (100),
	@ProductID varchar (20),
	@ProductDescription varchar (255),
	@ProductConversionValue varchar (100),
	@Active bit,
	@DataChangeDate DateTime,
	@AuditLogonID varchar(50)
)

AS

/******************************************************************
Purpose :	This Proc will Insert/Update the mapJobVBGroupProduct dest table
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

Authors	:	Sean Macklin	3-Nov-2015

History	:	

Notes	:	

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

IF EXISTS (SELECT mapJobVBGroupID FROM mapJobVBGroup WHERE mapJobID = @mapJobID AND GroupID = @GroupID)
BEGIN	--Update
	
	UPDATE mapJobVBGroupProduct
		Set	mapJobVBGroupProductID = @mapJobVBGroupProductID,
			mapJobID = @mapJobID,
			GroupID = @GroupID,
			GroupDescription = @GroupDescription,
			GroupConversionValue = @GroupConversionValue,
			ProductID = @ProductID,
			ProductDescription = @ProductDescription,
			ProductConversionValue = @ProductConversionValue,
			Active = @Active,
			DataChangeDate = @DataChangeDate,
			AuditLogonID = @AuditLogonID
	WHERE mapJobID = @mapJobID 
		AND GroupID = @GroupID
		And ProductID = @ProductID
		
END
ELSE	--Insert
BEGIN

	INSERT INTO mapJobVBGroupProduct (		
		mapJobVBGroupProductID,
		mapJobID,
		GroupID,
		GroupDescription,
		GroupConversionValue,
		ProductID,
		ProductDescription,
		ProductConversionValue,
		Active,
		DataChangeDate,
		AuditLogonID
	)
	VALUES (
		@mapJobVBGroupProductID,
		@mapJobID,
		@GroupID,
		@GroupDescription,
		@GroupConversionValue,
		@ProductID,
		@ProductDescription,
		@ProductConversionValue,
		@Active,
		@DataChangeDate,
		@AuditLogonID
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
