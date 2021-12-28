/****** Object:  User Defined Function dbo.mapfn_ValidBAFFEmployeeDates    Script Date: 2003-06-12 10:37:39 AM ******/
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[mapfn_ValidBAFFEmployeeDates]') and xtype in (N'FN', N'IF', N'TF'))
drop function [dbo].[mapfn_ValidBAFFEmployeeDates]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS OFF 
GO

/****** Object:  User Defined Function dbo.mapfn_ValidBAFFEmployeeDates    Script Date: 2003-06-12 10:37:39 AM ******/
CREATE FUNCTION [dbo].[mapfn_ValidBAFFEmployeeDates] 
	(
	@intJobsID 	int
	)

RETURNS TABLE 

AS

RETURN 

SELECT	RecordID,
		DateOfBirth,
		HireDate,
		AdjustedHireDate,
		TerminationDate,
		RetirementDate,
		LeaveOfAbsenceDate,
		DeathDate,
		ClassDate,
		OrgDate1,
		OrgDate2,
		OrgDate3,
		OrgDate4,
		OrgDate5,
		AddressChangeDate,
		LeaveOfAbsenceReturnDate,
		MedicareABeginDate,
		MedicareAEndDate,
		MedicareBBeginDate,
		MedicareBEndDate,
		LocationChangeDate,
		LTDDate,
		LTDReturnDate
		
FROM		BAFFInEmployees

WHERE	mapJobsID = @intJobsID
AND		(ISDATE([DateOfBirth]) = 1 OR [DateOfBirth] IS NULL)
AND		(ISDATE([HireDate]) = 1 OR [HireDate] IS NULL)
AND		(ISDATE([AdjustedHireDate]) = 1 OR [AdjustedHireDate] IS NULL)
AND		(ISDATE([TerminationDate]) = 1 OR [TerminationDate] IS NULL)
AND		(ISDATE([RetirementDate]) = 1 OR [RetirementDate] IS NULL)
AND		(ISDATE([LeaveOfAbsenceDate]) = 1 OR [LeaveOfAbsenceDate] IS NULL)
AND		(ISDATE([DeathDate]) = 1 OR [DeathDate] IS NULL)
AND		(ISDATE([ClassDate]) = 1 OR [ClassDate] IS NULL)
AND		(ISDATE([OrgDate1]) = 1 OR [OrgDate1] IS NULL)
AND		(ISDATE([OrgDate2]) = 1 OR [OrgDate2] IS NULL)
AND		(ISDATE([OrgDate3]) = 1 OR [OrgDate3] IS NULL)
AND		(ISDATE([OrgDate4]) = 1 OR [OrgDate4] IS NULL)
AND		(ISDATE([OrgDate5]) = 1 OR [OrgDate5] IS NULL)
AND		(ISDATE([AddressChangeDate]) = 1 OR [AddressChangeDate] IS NULL)
AND		(ISDATE([LeaveOfAbsenceReturnDate]) = 1 OR [LeaveOfAbsenceReturnDate] IS NULL)
AND		(ISDATE([MedicareABeginDate]) = 1 OR [MedicareABeginDate] IS NULL)
AND		(ISDATE([MedicareAEndDate]) = 1 OR [MedicareAEndDate] IS NULL)
AND		(ISDATE([MedicareBBeginDate]) = 1 OR [MedicareBBeginDate] IS NULL)
AND		(ISDATE([MedicareBEndDate]) = 1 OR [MedicareBEndDate] IS NULL)
AND		(ISDATE([LocationChangeDate]) = 1 OR [LocationChangeDate] IS NULL)
AND		(ISDATE([LTDDate]) = 1 OR [LTDDate] IS NULL)
AND		(ISDATE([LTDReturnDate]) = 1 OR [LTDReturnDate] IS NULL)



GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

