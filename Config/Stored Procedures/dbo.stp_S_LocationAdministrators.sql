SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_LocationAdministrators    Script Date: 6/5/2002 2:49:24 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_LocationAdministrators]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_LocationAdministrators]
GO


/****** Object:  Stored Procedure dbo.stp_S_LocationAdministrators    Script Date: 05/01/2002 3:08:18 PM ******/

CREATE Procedure stp_S_LocationAdministrators
	@EmpLocationID int ,
	@CNFClientID int,
	@CNFServerInfoID int
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/5/2002
	Created By		: Yogesh P
	Description		: This Procedure lists the Administrators defined for s specific Location.

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition

declare @EmpLocationID int
declare @CNFUserName varchar(50)
declare @CNFClientID int

set @EmpLocationID = 1
set @CNFClientID = 1
set @CNFUserName = "jdepp"

 End Test Variable Definition**/


Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	set @cmd = 'Select CampAdmin.AdministrationID,CampAdmin.FirstName,CampAdmin.LastName,
			(select case count(*)  when 0 then 0 else 1 end  
			from '+ltrim(@CampDBName)+'.dbo.EmpLocationAdmin CampLocAdmin 
				where CampLocAdmin.EmployersLocationID =  '+ltrim(@EmpLocationID)+' and
				 CampLocAdmin.AdministrationID = CampAdmin.AdministrationID)  as Checked
			 from  '+ltrim(@CampDBName)+'.dbo.Administration CampAdmin where 
			CampAdmin.EmployersID = '+ltrim(@CNFClientID)+'  and (CampAdmin.Terminationdate is null)'
	Exec (@cmd)

END








GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

