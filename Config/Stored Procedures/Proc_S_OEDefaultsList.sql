SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_OEDefaultsList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_OEDefaultsList]
GO
Create Procedure stp_S_OEDefaultsList
	@EmployersID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 7/14/2002
 	Created By			: Yogesh P
	Description			: This Procedure returns the List of Products Configured for OEDefaults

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

	Set @cmd = ' Select Distinct oe.ProductsID,p.ProductName from '+ltrim(@CampDBName)+'.dbo.OEDefaults oe INNER JOIN '+ltrim(@CampDBName)+'.dbo.NextYearProducts p 
		ON oe.ProductsID = p.ProductsID and oe.EmployersID = p.EmployersID and oe.EmployersID = '+ltrim(@EmployersID)+' Order By p.ProductName '
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

