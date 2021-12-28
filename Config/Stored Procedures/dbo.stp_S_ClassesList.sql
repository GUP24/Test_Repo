SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_ClassesList    Script Date: 6/5/2002 2:49:22 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_ClassesList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_ClassesList]
GO
/****** Object:  Stored Procedure dbo.stp_S_ClassesList    Script Date: 05/01/2002 3:08:17 PM ******/
Create Procedure stp_S_ClassesList
	@EmployersID int,
	@CNFServerInfoID int

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/7/2002
	Created By		: Yogesh P
	Description		: This procedure provides a list of Classes that have been defined for an Employer

	Modification Date	: 3/14/2003
	Modified By		: yogesh
	Description		: ordered the data by eeclassid rather than classname
**/

/** Test Variable Definition
Declare @EmployersID int
Declare  @CNFServerInfoID int

Set @EmployersID  = 1
Set @CNFServerInfoID =3
End Test Variable Definition **/

/** On 01/28/2003 **/
/** Will remove Order by eecl.eeClassID **/
/** ON cl.eeClassID = eecl.eeClassID Where cl.EmployersID = '+ltrim(@EmployersID)+' Order by eecl.eeClassID Order by cl.ClassName ' **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1200)

BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	/** 3/14/2003 START **/
	set @cmd = 'select cl.ClassName,eecl.eeClassID,convert(varchar(50),eecl.eeClassID)'+'+"-"+'+'eecl.Name as Name,eecl.Description,cl.EmployersID
			from '+ltrim(@CampDBName)+'.dbo.eeClasses eecl INNER JOIN  '+ltrim(@CampDBName)+'.dbo.Classes cl 
			ON cl.eeClassID = eecl.eeClassID Where cl.EmployersID = '+ltrim(@EmployersID)+' Order by eecl.eeClassID '
	/** 3/14/2003 END **/
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 

