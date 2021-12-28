SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_OEDefaultsList    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_OEDefaultsList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_OEDefaultsList]
GO


/****** Object:  Stored Procedure dbo.stp_S_OEDefaultsList    Script Date: 05/01/2002 3:08:18 PM ******/

Create Procedure stp_S_OEDefaultsList
	@EmployersID int,
	@CNFServerInfoID int
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/29/2002
	Created By		: Yogesh P
	Description		: This Procedure returns the List of Products and thier OE Configurations

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @EmployersID int
Declare @CNFServerInfoID int

Set @EmployersID = 1
Set @CNFServerInfoID = 4
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd = 'Select p.ProductsID,p.ProductName,
			Case (Select Count(*) from '+ltrim(@CampDBName)+'.dbo.OEDefaults Where ProductsID = p.ProductsID)
				When 0 then 0 When 1 then 1 End as HasOEDefaultOption,
			Case (Select count(*) from '+ltrim(@CampDBName)+'.dbo.OEDefaultReplaceOptions Where ProductsID = p.ProductsID)
				When 0 then 0 Else 1 End as HasReplaceOption
			from '+ltrim(@CampDBName)+'.dbo.NextYearProducts p  Where p.EmployersID = '+ltrim(@EmployersID)+' Order By p.ProductsID'

	Exec (@cmd)

END



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

