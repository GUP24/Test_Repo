SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_ProductsByCoverages]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_ProductsByCoverages]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_ProductsByCoverages
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
02/10/2003	Pradeep		Add Product Type 11 in the List
03/03/2004	yogesh			records in reduced volume state cannot be recalculated
********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_ProductsByCoverages]
(
	@intPersonsID	INT,
	@intEmployersID	INT
)
AS
SELECT 	eeproducttypeid, 
	productsid, 
	productname 
FROM 	products 
where employersid = @intEmployersID
AND eeProductTypeID IN (1,2,3,4,5,6,11) 
AND ProductCampusTypeFlag = 0 
AND (productsid IN (SELECT 	productsid 
			FROM 	personcoverage 
			WHERE personsid = @intPersonsID
			AND employersid = @intEmployersID ) 
OR productsid IN (SELECT productsid 
			FROM Apppersoncoverage 
			WHERE personsid = @intPersonsID
			AND employersid = @intEmployersID)
or productsid IN (SELECT productsid 
			FROM PendingPersCoverage 
			WHERE personsid = @intPersonsID
			AND employersid = @intEmployersID))

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
