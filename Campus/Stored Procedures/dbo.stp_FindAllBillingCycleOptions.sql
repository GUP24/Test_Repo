If exists (select * from sysobjects where id = object_id(N'[dbo].[stp_FindAllBillingCycleOptions]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_FindAllBillingCycleOptions]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

-- Ok for Campus 4.0 - PK
CREATE PROCEDURE dbo.stp_FindAllBillingCycleOptions 
(
	@iEmployersID int,
	@iBillingCycleID int
)
WITH ENCRYPTION
AS


/********************************************************************************
FOR:		stp_FindAllBillingCycleProducts
CAMPUS VERSION: 
DATE CREATED:	[Date]
AUTHOR: 	[Author Name]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
09/19/2003	sdarisipudi	Fix for #4798: Options only that have BillingRules defined
****************************************************************************/

Declare @cmd varchar(5000)

Set @cmd = 'SELECT DISTINCT O.OptionsID, O.OptionName 
FROM EmployersBillingCycle EBC 
INNER JOIN Options O ON O.ProductsID = EBC.ProductsID AND O.OptionsID = EBC.OptionsID AND O.EmployersID = EBC.EmployersID 
WHERE EBC.EmployersID = ' + ltrim(@iEmployersID) + 
' AND O.OptionsID IN (SELECT EBR.OptionsID FROM EmployersBillingRule EBR WHERE EBR.ProductsID = EBC.ProductsID)' -- 9/19, SD

If @iBillingCycleID IS NOT NULL AND @iBillingCycleID <> -1
	Set @cmd = @cmd + ' AND EBC.BillingCycleID = ' + ltrim(@iBillingCycleID) 

Exec (@cmd)

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[stp_FindAllBillingCycleOptions]  TO [eeCampus]
GO