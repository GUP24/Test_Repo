CREATE PROCEDURE [stage].[sp_Sync_InsertUpdate_mapiMaxOutboundConfig]
(
	@mapSSRSReportID int,
	@ReportPath varchar(1000),
	@DataChangeDate datetime,
	@AuditLogonID varchar(50)
)
AS

/*************************************************************************
Purpose :	This Proc will Insert/Update the mapiMaxOutboundConfig table 
			when MCC syncs data between environments
Inputs	:	
Returns	:	
Created	:	10/06/2013
History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

BEGIN TRY

	INSERT INTO mapiMaxOutboundConfig (
		 mapJobID
		,GroupID
		,GroupDescription
		,GroupConversionValue
		,ProductID
		,ProductDescription
		,ProductConversionValue
		,ChangesOnly
		,Active
		,DataChangeDate
		,AuditLogonID
	)
	VALUES (
		 @mapJobID
		,@GroupID
		,@GroupDescription
		,@GroupConversionValue
		,@ProductID
		,@ProductDescription
		,@ProductConversionValue
		,@ChangesOnly
		,@Active
		,GETDATE()
		,SUSER_SNAME()
	)
END

END TRY
BEGIN CATCH

	--Get the SP Name from the SysObjects Table
	SELECT @varSPName = Name FROM SysObjects WHERE ID = @@PROCID
	
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	RAISERROR(@varMessage, 16, 1)

END CATCH;

GO

EXEC DBA.StageToDBO

GO
