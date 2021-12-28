SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_ClassProductList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_ClassProductList]
GO

Create Procedure stp_S_ClassProductList
	@EmployersID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 7/30/2002
	Created By			: Yogesh P
	Description				: This Procedure returns a list of Valid Classes and Product for an Employer

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = 'Select Distinct co.eeClassID,c.ClassName,co.ProductsID,p.ProductName from
			'+ltrim(@CampDBName)+'.dbo.NextYearClassesOptions co INNER JOIN '+ltrim(@CampDBName)+'.dbo.Classes c ON  c.eeClassID = co.eeClassID 
				INNER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearProducts p ON p.ProductsID = co.ProductsID 
				Where co.EmployersID = '+ltrim(@EmployersID)+' Order By c.ClassName,p.ProductName'

	Exec (@cmd)

END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

