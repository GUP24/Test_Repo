SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_OEDefaultReplaceOptionsList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_OEDefaultReplaceOptionsList]
GO

Create Procedure stp_S_OEDefaultReplaceOptionsList
	@EmployersID int,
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

	Set @cmd = 'Select odr.ProductsID,p.ProductName from '+ltrim(@CampDBName)+'.dbo.OEDefaultReplaceOptions odr INNER JOIN  '+(@CampDBName)+'.dbo.NextYearProducts  p ON odr.ProductsID = p.ProductsID 
		and odr.EmployersID = '+ltrim(@EmployersID)+' Order By p.ProductName'
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

