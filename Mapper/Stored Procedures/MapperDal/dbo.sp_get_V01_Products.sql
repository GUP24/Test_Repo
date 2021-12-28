CREATE PROCEDURE stage.sp_get_V01_Products
(
	@intJobID int
)

AS

/*************************************************************************
Purpose :	Returns VB Products 
Inputs	:	
Returns	:	None
Created	:	07/20/2013
History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

BEGIN TRY

IF EXISTS (SELECT 1 FROM mapJobVBProduct WHERE mapJobID = @intJobID)
BEGIN
	SELECT 
		ProductID,
		ProductDescription,
		ConversionValue,
		Active
	FROM mapJobVBProduct
	WHERE mapJobID = @intJobID
END
ELSE
BEGIN
	SELECT 
		dwProductID as ProductID,
		dwBusinessLineCode as ProductDescription,
		BenefitID as ConversionValue,
		CONVERT(bit, 1) as Active
	FROM mapDWProducts
	WHERE mapJobID = @intJobID
END

END TRY
BEGIN CATCH

	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	RAISERROR(@varMessage, 16, 1)

END CATCH;

go
dba.stagetodbo
go
