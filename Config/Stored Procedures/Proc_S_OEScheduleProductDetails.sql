SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_OEScheduleProductDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_OEScheduleProductDetails]
GO

Create Procedure stp_S_OEScheduleProductDetails
	@OEPlanInfoID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		:
	Created By		:
	Description		:

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)

BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = 'Select Distinct oes.OESchedulesID,oes.eeClassID,nyclo.ProductsID,nyp.ProductName,
		(Select Count(*) from '+ltrim(@CampDBName)+'.dbo.OEScheduleProducts Where ProductsID = nyp.ProductsID and OESchedulesID = oes.OESchedulesID) as IsConfigured
		From '+ltrim(@CampDBName)+'.dbo.OESchedules oes INNER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearClassesOptions nyclo ON nyclo.eeClassID = oes.eeClassID and nyclo.EmployersID = oes.EmployersID
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearProducts nyp ON nyp.ProductsID = nyclo.ProductsID
		Where oes.OEEmployerPlanInfoID = '+ltrim(@OEPlanInfoID)+' Order By oes.OESchedulesID,oes.eeClassID,nyp.ProductName '
	--print @cmd
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

