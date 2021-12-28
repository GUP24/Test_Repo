SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

Create Procedure stage.stp_S_EmployerLocationDetails
	@EmployerLocationID int,
	@CNFServerInfoID int
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/5/2002
	Created By		: Yogesh P
	Description		: This Procedure returns the details of a specific EmployersLocation

	Modification Date	: 8/11/2009
	Modified By		: Subhash
	Description		: Modified to return eeAdminRoleGroupIDs as string. Rel 9.10 QC# 7755
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1500)
Declare @strARLA varchar(50)
DECLARE @stmt nvarchar(750)
DECLARE @paramdef nvarchar(127)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	set @stmt = 'Select @strARLA = coalesce(@strARLA+"_","")+cast(eeAdminRoleGroupID as varchar(10)) 
				from '++ltrim(@CampDBName)+'.dbo.emplocadminrolegroupaccess
				where employerslocationid = '+ltrim(@EmployerLocationID)
	Set @paramdef=N' @strARLA varchar(50) OUTPUT ' 
	EXEC sp_executesql @stmt, @paramdef, @strARLA OUTPUT

	Set @cmd = 'Select el.EmployersLocationID,el.EmployersID,el.Name,el.EmployerKey,el.Address,el.Address2,
			el.City,el.State,el.Zip,el.Country,el.Phone,el.Fax,el.WebSite,el.LocationFlag,el.AuditlogonID,el.DataChangeDate,
			el.County,el.AdminEmailID,el.AdminContactName,el.FastAppLocationFlag, "'+ltrim(isnull(@strARLA,""))+'" as AdminRoleLocAccess, 
			(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo u INNER JOIN CNF_Logon l 
				ON u.CNFUserInfoID = l.CNFUserInfoID and l.CNFLogonID = el.AuditLogonID) as LastLogonName
			from '+ltrim(@CampDBName)+'.dbo.EmployersLocation el where el.EmployersLocationID = '+ltrim(@EmployerLocationID)

	Exec (@cmd)
END
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

