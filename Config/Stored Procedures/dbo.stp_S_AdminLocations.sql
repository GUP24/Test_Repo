SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_AdminLocations    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_AdminLocationsList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_AdminLocationsList]
GO
/****** Object:  Stored Procedure dbo.stp_S_AdminLocations    Script Date: 05/01/2002 3:08:16 PM ******/
Create Procedure stp_S_AdminLocationsList
	@EmployersID int,
	@AdministrationID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/5/2002
	Created By			: Yogesh P
	Description			: This Procedure returns a List of Location associated with an Administrator

	Modification Date	:
	Modified By			:
	Description			:
**/

/** Test Variable Definition
Declare 	@EmployersID int
Declare  	@AdministrationID int
Declare 	@CNFServerInfoID int

Set @EmployersID = 34
Set @AdministrationID = 239
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)

BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output
	set @cmd =  'select el.EmployersID,e.Name as EmployerName,el.EmployersLocationID, el.Name ,
				Case (select count(*)  from '+ltrim(@CampDBName)+'.dbo.EmpLocationAdmin ela
				where ela.AdministrationID = '+ltrim(@AdministrationID)+' and ela.EmployersLocationID = el.EmployersLocationID and ela.EmployersID = el.EmployersID) when 0 then 0 else 1 end as IsConfigured
			from '+ltrim(@CampDBName)+'.dbo.EmployersLocation el INNER JOIN '+ltrim(@CampDBName)+'.dbo.Employers e ON el.EmployersID = e.EmployersID
			where el.EmployersID = '+ltrim(@EmployersID)+' order by el.Name'
--	print @cmd
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
