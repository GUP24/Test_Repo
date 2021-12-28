create procedure stage.sp_br_TaxFlag
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)

AS


/******************************************************************
Purpose :	This Proc will set the tax flag fields to correct values

Inputs  :   intEmployersID	- Employer ID
			intJobsID		- Job ID
			vcTableName		- Name of the table where conversion will take place
			vcFieldName		- Name of the field where the data resides
		
Returns :   None

Authors	:	Hung Bui	08/30/2002

History:	Hung Bui	08/30/2002		Created

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID	= 49
SET @intJobsID		= 12

EXEC	sp_br_TaxFlag @intEmployersID, @intJobsID
*******************************************************************/

DECLARE	@intError		int

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


-- Prior to 4.5, TaxFlag field was not available, flag TaxFlag to -1
UPDATE	EC
SET		TaxFlag = '-1'
FROM	BAFFInEmployeeCoverage AS EC
WHERE	(EC.ERRORFLAG = 0 OR EC.ERRORFLAG IS NULL)
AND 	TaxFlag IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


-- Prior to 4.5, there is no pre/post tax, we have to put the values into appropriate columns
-- TaxFlag: 0 == PostTax, 1 == PreTax, 2 == N/A (PostTax), 3 == Both
UPDATE	EC
SET		PayPeriodCostPosttax = PayPeriodCost,
		PayPeriodCost = '0'
FROM	BAFFInEmployeeCoverage AS EC
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = EC.ProductsID
WHERE	EC.TaxFlag = '-1'
AND		PROD.TaxBasis IN (0, 2)
AND		CAST(PayPeriodCost AS float) != 0


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


-- Set employee coverage record's tax flag field to what is set in products table
UPDATE	EC
SET		TaxFlag = CAST(PROD.TaxBasis AS varchar)
FROM	BAFFInEmployeeCoverage AS EC
		INNER JOIN camProducts AS PROD
			ON PROD.ProductsID = EC.ProductsID
WHERE	EC.TaxFlag != CAST(PROD.TaxBasis AS varchar)
OR		EC.TaxFlag IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error! There was a problem while initialize TaxFlag to -1'
			WHEN 2 THEN 'Error! There was a problem while initialize Cost fields.'
			WHEN 3 THEN 'Error! There was a problem while initialize EmployeeCoverage TaxFlag field.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
