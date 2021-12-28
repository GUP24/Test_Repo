CREATE PROCEDURE stage.sp_get_VB_Products
(
	@xmlGroups xml,
	@bitBreakOutLife bit
)

AS

/*************************************************************************
Purpose :	Returns VB products for the groups passed in
Inputs	:	
Returns	:	None
Created	:	06/12/2013
History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

BEGIN TRY

SELECT DISTINCT 
	CASE 
		WHEN @bitBreakOutLife = 1
		THEN CASE WHEN BusinessLineCode = 'Life' THEN SourceProductID + PolicyRelationShipCode ELSE SourceProductID END
		ELSE SourceProductID
	END as ProductID
	,CASE
		WHEN @bitBreakOutLife = 1
		THEN CASE WHEN BusinessLineCode = 'Life' THEN BusinessLineCode + Lvl ELSE BusinessLineCode END
		ELSE BusinessLineCode
	END as BusinessLineCode 
	,'' as ConversionValue
	,CONVERT(bit, 0) as Active
FROM voldmGroupProducts v
	inner join (
		SELECT 'E' as PolicyRelationShipCode, ' - Employee' as Lvl UNION
		SELECT 'S' as PolicyRelationShipCode, ' - Spouse' as Lvl UNION
		SELECT 'C' as PolicyRelationShipCode, ' - Child' as Lvl) p
			on 1=1
WHERE GroupID IN 
	(SELECT DISTINCT tbl.col.value('@GroupID[1]', 'varchar(60)') AS GroupID					
	 FROM @xmlGroups.nodes('/rows/row') tbl(col))
ORDER BY CASE 
		WHEN @bitBreakOutLife = 1
		THEN CASE WHEN BusinessLineCode = 'Life' THEN SourceProductID + PolicyRelationShipCode ELSE SourceProductID END
		ELSE SourceProductID
	END, CASE
		WHEN @bitBreakOutLife = 1
		THEN CASE WHEN BusinessLineCode = 'Life' THEN BusinessLineCode + Lvl ELSE BusinessLineCode END
		ELSE BusinessLineCode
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
