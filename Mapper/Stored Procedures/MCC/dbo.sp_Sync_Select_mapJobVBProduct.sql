CREATE PROCEDURE stage.sp_Sync_Select_mapJobVBProduct
(
	@intEmployersID int,
	@intJobsID int
)

AS

/******************************************************************
Purpose :	This Proc will select data from the mapJobVBProduct source
			table when MCC syncs data between environments.
			
Inputs  :   intEmployersID
			intJobsID
			
Returns :   None

Authors	:	Jeremy Gannaway		02/05/2012

History	:	

Notes	:	

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

SELECT
	 mapJobVBProductID
	,mapJobID
	,ProductID
	,ProductDescription
	,ConversionValue
	,Active
	,DataChangeDate
	,AuditLogonID
FROM mapJobVBProduct
WHERE mapJobID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 'Error There was a problem selecting the data'			

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
