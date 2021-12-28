SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_EmployerLocations    Script Date: 6/5/2002 2:49:23 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_EmployerLocations]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_EmployerLocations]
GO
/****** Object:  Stored Procedure dbo.stp_S_EmployerLocations    Script Date: 05/01/2002 3:08:18 PM ******/
CREATE Procedure stp_S_EmployerLocations
	@EmployersID int,
	@CNFServerInfoID int
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/5/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a List of Location Defined for the Employer

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(750)

BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	 set @cmd = 'select CampEmpLoc.EmployersLocationID,CampEmpLoc.Name
			from '+ltrim(@CampDBName)+'.dbo.EmployersLocation CampEmpLoc 
				where CampEmpLoc.EmployersID = '+ltrim(@EmployersID)+' order by CampEmpLoc.Name'
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

