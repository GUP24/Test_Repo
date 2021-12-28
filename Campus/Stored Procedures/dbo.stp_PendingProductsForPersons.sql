SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_PendingProductsForPersons]') 
		AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
DROP PROCEDURE [dbo].[stp_PendingProductsForPersons]
go
/******************************************************************************************
PROCEDURE NAME:	stp_PendingProductsForPersons
AUTHOR:		Tamara
DATE CREATED:	06/12/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
2/2/2005	Carlis		Spec 65-07 - Add eeApprovalFlagID = 3
				Also reworked to get rid of nested subqueries
********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_PendingProductsForPersons]
(
	@intPersonsID		INT,
	@intInterOfficeId	INT
)

AS

--Begin Test Data
--declare	@intPersonsID INT,@intInterOfficeId INT
--select @intPersonsID=1
--End Test Data

--Begin Variable Declaration
DECLARE @tblProduct table(
	ProductsID int,
	ProductOrder tinyint)
--End Variable Declaration

INSERT INTO @tblProduct
SELECT 	p.ProductsID,p.ProductOrder
FROM 	appPersonCoverage apc 
	INNER JOIN Products p ON apc.ProductsID = p.ProductsID
WHERE 	personsid = @intPersonsID 
	AND p.eeProductTypeID NOT IN (12,13) 
	AND apc.eeApprovalFlagID IN (2,3)
        AND (apc.CoverageEndDate IS Null
		OR (DateDiff(day,getDate(),apc.CoverageEndDate) > 0
			AND DateDiff(day,apc.CoverageChangeDate,apc.CoverageEndDate) <> 0))

INSERT INTO @tblProduct
SELECT 	p.ProductsID,p.ProductOrder
FROM pendingPersCoverage apc
	INNER JOIN Products p ON apc.ProductsID = p.ProductsID
WHERE personsid = @intPersonsID
	AND p.eeProductTypeID NOT IN (12,13) 
	AND eeApprovalFlagID IN (2,3)
	AND(CoverageEndDate IS Null
		OR (DateDiff(day,getDate(),CoverageEndDate) > 0 
			AND DateDiff(day,CoverageChangeDate,CoverageEndDate) <> 0))

SELECT 	DISTINCT ProductsID, ProductOrder
FROM	@tblProduct
ORDER BY ProductOrder
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
   