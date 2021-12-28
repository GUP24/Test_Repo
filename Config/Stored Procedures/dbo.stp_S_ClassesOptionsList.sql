SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_ClassesOptionsList    Script Date: 6/5/2002 2:49:22 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_ClassesOptionsList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_ClassesOptionsList]
GO
/****** Object:  Stored Procedure dbo.stp_S_ClassesOptionsList    Script Date: 05/01/2002 3:08:17 PM ******/
CREATE Procedure stp_S_ClassesOptionsList
	@OptionsID int,
	@ProductsID int,
	@EmployersID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/1/2002
	Created By		: Yogesh P
	Description		: This Procedure selects the List of ClassesOptions Defined for the Option

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @TableName varchar(50)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag = 0
		Set @TableName = 'ClassesOptions'
	Else If @NYFlag = 1
		Set @TableName = 'NextYearClassesOptions'
	Else If @NYFlag = 2
		Set @TableName = 'ClassesOptions'

	Set @cmd = 'Select c.eeClassID,convert(varchar(50),c.eeClassID)'+'+"-"+'+'c.ClassName as ClassName,co.ProductsID,co.EmployersID,co.OptionsID,co.EmployerKey,
					Case isnull(co.eeClassID,0) When 0 then 0 Else 1 End as Checked,	
			(Select count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearClassesOptions Where OptionsID = co.OptionsID 
				and EmployersID = co.EmployersID and ProductsID= co.ProductsiD and eeClassID = c.eeClassID) as NYFlag
		from '+ltrim(@CampDBName)+'.dbo.Classes c Left Outer Join '+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+'  co
		ON c.eeClassID = co.eeClassID and c.EmployersID = co.EmployersID and 
		co.OptionsID = '+ltrim(@OptionsID)+'  and co.EmployersID = '+ltrim(@EmployersID)+'  and co.ProductsID = '+ltrim(@ProductsID)+'
		Where c.EmployersID = '+ltrim(@EmployersID)+' Order By c.eeClassID '
	Exec (@cmd)
END
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

