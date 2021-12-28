if exists (select * from sysobjects where id = object_id(N'[dbo].[task_DependentStudentNonStudentOverage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[task_DependentStudentNonStudentOverage]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE Procedure dbo.task_DependentStudentNonStudentOverage

AS
/********************************************************************************
FOR:		task_DependentStudentNonStudentOverage
CAMPUS VERSION: 6.6
DATE CREATED:	05/16/2005
AUTHOR: 	Carlis Knight

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
5/23/2005	yogesh			rewriting the select to return results as expected so that the final stored procedure
							can just update the record.
8/15/2005	Carlis Knight	TD #4428 - Remove the filter for DependentOrder.
8/22/2008	Subhash			QC # 9157 - Exclude Ex-spouse from OAD email
________________________________________________________________________________
********************************************************************************/
SET NOCOUNT ON

Create table #tmp_OverageDependents 
	(
		DependentCoveragesID int,
		SetFlagValue tinyint,
		EmailFlag int,
		PersonsID int,
		PersonsCoverageID int,
		DependentsID int
	)

BEGIN
	-- Case 1 -- 	OverageCoverageFlag = 0 and eeDependentStatusID in (1,3) and Date Range <=60 : Update Value = 2 
	Insert into #tmp_OverageDependents
	SELECT 	dc.DependentCoveragesID, 
		2 as SetFlagValue,
		Case When (eps.ReceiveEmailFlag = 1) then
				Case 	When ((Select count(*) from EmailTemplates Where EmployersID = p.EmployersID and eeEmailTypesID = 14) > 0 AND d.eeDependentStatusID = 1) Then 15
					When ((Select count(*) from EmailTemplates Where EmployersID = p.EmployersID and eeEmailTypesID = 15) > 0 AND d.eeDependentStatusID = 3) Then 14
					Else 0 End
		Else 0
		End as EmailFlag,
		d.PersonsID,
		dc.PersonsCoverageID,
		d.DependentsID
	FROM	Dependents d 
		INNER JOIN eeDependentRelation eeDR ON d.eeDependentRelationID = eeDR.eeDependentRelationID
		INNER JOIN DependentCoverage dc ON d.DependentsID = dc.DependentsID 
		INNER JOIN PersonCoverage pc ON dc.PersonsCoverageID = pc.PersonsCoverageID 
		INNER JOIN Options o ON pc.OptionsID = o.OptionsID and pc.EmployersID = o.EmployersID
		INNER JOIN Persons p ON d.PersonsID = p.PersonsID
		INNER JOIN EmployerPersonStatus eps ON eps.EmployersID = p.EmployersID and eps.eePersonStatusID = p.eePersonStatusID
	WHERE 	o.OptOutFlag = 0	AND 
		eeDR.RelationType IN (4,5) AND eeDR.eeDependentRelationID != 28 AND
		--d.DependentOrder > 3 AND
		d.DateofBirth is NOT NULL AND 
		dc.OverageCoverageFlag = 0 AND			
		(dc.CoverageEndDate IS NULL OR dc.CoverageEndDate > getdate()) AND
		(pc.CoverageEndDate IS NULL OR pc.CoverageEndDate > getdate()) AND
		(
			(	o.NonStudentAge > 0 AND 
				datediff(day,getdate(),dateadd(year,o.NonStudentAge,d.DateOfBirth)) <= 60 AND
				d.eeDependentStatusID = 1
			)
			
		OR 
			(	o.StudentAge > 0 AND 
				datediff(day,getdate(),dateadd(year,o.StudentAge,d.DateOfBirth)) <= 60 AND
				d.eeDependentStatusID = 3
			)
			
		) 
	
	-- Case 2 -- 	OverageCoverageFlag = 0 and eeDependentStatusID in (1,3) and Date Range >0 : Update Value = 1			
	Insert into #tmp_OverageDependents
	SELECT 	dc.DependentCoveragesID, 
		1 as SetFlagValue,
		0 as EmailFlag,
		d.PersonsID,
		dc.PersonsCoverageID,
		d.DependentsID
	FROM	Dependents d 
		INNER JOIN eeDependentRelation eeDR ON d.eeDependentRelationID = eeDR.eeDependentRelationID
		INNER JOIN DependentCoverage dc ON d.DependentsID = dc.DependentsID 
		INNER JOIN PersonCoverage pc ON dc.PersonsCoverageID = pc.PersonsCoverageID 
		INNER JOIN Options o ON pc.OptionsID = o.OptionsID and pc.EmployersID = o.EmployersID
	WHERE 	o.OptOutFlag = 0	AND 
		eeDR.RelationType IN (4,5) AND  eeDR.eeDependentRelationID != 28 AND
		--d.DependentOrder > 3 AND
		d.DateofBirth is NOT NULL AND 
		dc.OverageCoverageFlag = 0 AND			
		(dc.CoverageEndDate IS NULL OR dc.CoverageEndDate > getdate()) AND
		(pc.CoverageEndDate IS NULL OR pc.CoverageEndDate > getdate()) AND
		(
			(	o.NonStudentAge > 0 AND 
				datediff(day,dateadd(year,o.NonStudentAge,d.DateOfBirth),getdate()) > 0 AND
				d.eeDependentStatusID = 1
			)
			
		OR 
			(	o.StudentAge > 0 AND 
				datediff(day,dateadd(year,o.StudentAge,d.DateOfBirth),getdate()) > 0 AND
				d.eeDependentStatusID = 3
			)
			
		) 
	
	-- Case 3 -- 	OverageCoverageFlag in (2,3) and eeDependentStatusID in (1,3) and Date Range >60 : Update Value = 0
	Insert into #tmp_OverageDependents
	SELECT 	dc.DependentCoveragesID, 
		0 as SetFlagValue,
		0 as EmailFlag,			
		d.PersonsID,
		dc.PersonsCoverageID,
		d.DependentsID
	FROM	Dependents d 
		INNER JOIN eeDependentRelation eeDR ON d.eeDependentRelationID = eeDR.eeDependentRelationID
		INNER JOIN DependentCoverage dc ON d.DependentsID = dc.DependentsID 
		INNER JOIN PersonCoverage pc ON dc.PersonsCoverageID = pc.PersonsCoverageID 
		INNER JOIN Options o ON pc.OptionsID = o.OptionsID and pc.EmployersID = o.EmployersID
	WHERE 	o.OptOutFlag = 0	AND 
		eeDR.RelationType IN (4,5) AND  eeDR.eeDependentRelationID != 28 AND
		--d.DependentOrder > 3 AND
		d.DateofBirth is NOT NULL AND 
		dc.OverageCoverageFlag in (2,3) AND
		(dc.CoverageEndDate IS NULL OR dc.CoverageEndDate > getdate()) AND
		(pc.CoverageEndDate IS NULL OR pc.CoverageEndDate > getdate()) AND
		(
			(	o.NonStudentAge > 0 AND 
				datediff(day,getdate(),dateadd(year,o.NonStudentAge,d.DateOfBirth)) > 60 AND
				d.eeDependentStatusID = 1
			)
			
		OR (	o.StudentAge > 0 AND datediff(day,getdate(),dateadd(year,o.StudentAge,d.DateOfBirth)) >
			60 AND d.eeDependentStatusID = 3 )
			
		) 
				
	-- Case 4 -- 	OverageCoverageFlag in (2,3) and eeDependentStatusID in (1,3) and Date Range >0 : Update Value = 1
	Insert into #tmp_OverageDependents
	SELECT 	dc.DependentCoveragesID, 
		1 as SetFlagValue,
		0 as EmailFlag,			
		d.PersonsID,
		dc.PersonsCoverageID,
		d.DependentsID
	FROM	Dependents d 
		INNER JOIN eeDependentRelation eeDR ON d.eeDependentRelationID = eeDR.eeDependentRelationID
		INNER JOIN DependentCoverage dc ON d.DependentsID = dc.DependentsID 
		INNER JOIN PersonCoverage pc ON dc.PersonsCoverageID = pc.PersonsCoverageID 
		INNER JOIN Options o ON pc.OptionsID = o.OptionsID and pc.EmployersID = o.EmployersID
	WHERE 	o.OptOutFlag = 0	AND 
		eeDR.RelationType IN (4,5) AND  eeDR.eeDependentRelationID != 28 AND
		--d.DependentOrder > 3 AND
		d.DateofBirth is NOT NULL AND 
		dc.OverageCoverageFlag in (2,3) AND
		(dc.CoverageEndDate IS NULL OR dc.CoverageEndDate > getdate()) AND
		(pc.CoverageEndDate IS NULL OR pc.CoverageEndDate > getdate()) AND
		(
			(	o.NonStudentAge > 0 AND 
				datediff(day,dateadd(year,o.NonStudentAge,d.DateOfBirth),getdate()) > 0 AND
				d.eeDependentStatusID = 1
			)
			
		OR 
			(	o.StudentAge > 0 AND 
				datediff(day,dateadd(year,o.StudentAge,d.DateOfBirth),getdate()) > 0 AND
				d.eeDependentStatusID = 3
			)
			
		) 
				
	-- Case 5 -- 	OverageCoverageFlag = 1 and eeDependentStatusID in (1,3) and Date Range >0 : Update Value = 0
	Insert into #tmp_OverageDependents
	SELECT 	dc.DependentCoveragesID, 
		0 as SetFlagValue,
		0 as EmailFlag,			
		d.PersonsID,
			dc.PersonsCoverageID,
		d.DependentsID
	FROM	Dependents d 
		INNER JOIN eeDependentRelation eeDR ON d.eeDependentRelationID = eeDR.eeDependentRelationID
		INNER JOIN DependentCoverage dc ON d.DependentsID = dc.DependentsID 
		INNER JOIN PersonCoverage pc ON dc.PersonsCoverageID = pc.PersonsCoverageID 
		INNER JOIN Options o ON pc.OptionsID = o.OptionsID and pc.EmployersID = o.EmployersID
	WHERE 	o.OptOutFlag = 0	AND 
		eeDR.RelationType IN (4,5) AND  eeDR.eeDependentRelationID != 28 AND
		--d.DependentOrder > 3 AND
		d.DateofBirth is NOT NULL AND 
		dc.OverageCoverageFlag = 1 AND
		(dc.CoverageEndDate IS NULL OR dc.CoverageEndDate > getdate()) AND
		(pc.CoverageEndDate IS NULL OR pc.CoverageEndDate > getdate()) AND
		(
			(	o.NonStudentAge > 0 AND 
				datediff(day,getdate(),dateadd(year,o.NonStudentAge,d.DateOfBirth)) > 0 AND
				d.eeDependentStatusID = 1
			)
			
		OR 
			(	o.StudentAge > 0 AND 
				datediff(day,getdate(),dateadd(year,o.StudentAge,d.DateOfBirth)) > 0 AND
				d.eeDependentStatusID = 3
			)
			
		) 
	
	-- Case 6 -- 	OverageCoverageFlag > 0 and eeDependentStatusID in (2,4)  : Update Value = 0
	Insert into #tmp_OverageDependents
	SELECT 	dc.DependentCoveragesID, 
		0 as SetFlagValue,
		0 as EmailFlag,			
		d.PersonsID,
		dc.PersonsCoverageID,
		d.DependentsID
	FROM	Dependents d 
		INNER JOIN eeDependentRelation eeDR ON d.eeDependentRelationID = eeDR.eeDependentRelationID
		INNER JOIN DependentCoverage dc ON d.DependentsID = dc.DependentsID 
		INNER JOIN PersonCoverage pc ON dc.PersonsCoverageID = pc.PersonsCoverageID 
		INNER JOIN Options o ON pc.OptionsID = o.OptionsID and pc.EmployersID = o.EmployersID
	WHERE 	o.OptOutFlag = 0	AND 
		eeDR.RelationType IN (4,5) AND  eeDR.eeDependentRelationID != 28 AND
		--d.DependentOrder > 3 AND
		d.DateofBirth is NOT NULL AND 
		dc.OverageCoverageFlag > 0 AND
		d.eeDependentStatusID in (2,4) AND
		(dc.CoverageEndDate IS NULL OR dc.CoverageEndDate > getdate()) AND
		(pc.CoverageEndDate IS NULL OR pc.CoverageEndDate > getdate()) AND
		( o.NonStudentAge > 0 OR o.StudentAge > 0 ) 
	
	
	Select * from #tmp_OverageDependents
	
	Drop table #tmp_OverageDependents

END
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
