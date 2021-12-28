/****** Object:  Stored Procedure dbo.BAFFDepOnlyInfoSelect    Script Date: 11/20/2006 3:18:41 PM ******/
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[BAFFDepOnlyInfoSelect]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[BAFFDepOnlyInfoSelect]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

/****** Object:  Stored Procedure dbo.BAFFDepOnlyInfoSelect    Script Date: 11/20/2006 3:18:41 PM ******/
CREATE PROCEDURE  BAFFDepOnlyInfoSelect
	@EmployerID Int
        
AS

SET NOCOUNT ON

select 
		PD.SSN as DepSSN,
		P.SSN,
		PD.PersonID,
		E.employerID,
		PD.dependentId,
--		CASE 
--			WHEN PD.ExternalKey = '' THEN 50 + PD.dependentId
--			ELSE PD.ExternalKey
--		END AS DependentID,
		PD.FName,
		PD.MName,
		PD.LName,
		PD.gender,
		Cast (PD.DateOfBirth as datetime(8)) AS DateOfBirth,    
		MS.MaritalStatusDesc,
		PD.relationTypeId,
		PD.DependentStatusID,
		PD.StateOfBirth,
		PD.Occupation,
--		PD.dependentId AS ExternalKey
		PD.ExternalKey
from 	persondependent PD
        join Employer E				on 	E.employerID 		= 	PD.EmployerID
        join Person P   			on  P.PersonId 			= 	PD.PersonId
        join UPCMaritalStatus MS	on  MS.MaritalStatusId 	= 	P.MaritalStatusID
where 	PD.employerID = @EmployerID 
and 	PD.relationtypeID !=0
and		PD.DependentID > 0

select 
    	PB.Personid,
    	P.ssn,
    	E.employerID,
    	PB.beneficiaryId,
    	PB.LName,
    	MS.MaritalStatusDesc,
    	PB.relationTypeId
from 	personbeneficiary PB
    	join Employer E				on 	E.employerID 		= 	PB.EmployerID
        join Person P   			on  P.PersonId 			= 	PB.PersonId
        join UPCMaritalStatus MS	on  MS.MaritalStatusId 	= 	P.MaritalStatusID
where 	PB.employerID = @EmployerID 
and 	PB.relationtypeID !=0
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

