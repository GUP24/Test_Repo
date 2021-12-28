SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_MapperNextYearPersonCoveragesInfo    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_MapperNextYearPersonCoveragesInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_MapperNextYearPersonCoveragesInfo]
GO

CREATE PROCEDURE [dbo].[sp_get_MapperNextYearPersonCoveragesInfo]
							@intMapEmpID	int,
							@intMapJobID	int

/******************************************************************
Purpose :   This stored procedure will return CampusPersonsID from Mapper AppPersonCoverage50 table

Inputs  :	@intMapJobID	map job  id

Returns :   record set

Authors :	Hung Bui	Created		02/21/2003
			Hung Bui	Mofified 	03/14/2003	5.0
			Thuy Bui	Modified	10/09/2003	Modified for NISD H02 Cancer Critical Illness Load
			Thuy Bui	Modified	07/15/2004	Pull record with change flag = null or = 'S'
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @varSPMapperData	varchar(255)

EXEC	sp_mapGetDBRegValue @intMapEmpID, @intmapJobID, 'CancerCriticalIllness',  	@varSPMapperData OUTPUT

IF	@varSPMapperData IS NOT NULL
	BEGIN
		-- Only EC record is available
		SELECT 	DISTINCT
				[PersonsID] = PC.[CampusPersonsID]
		FROM	AppPersonCoverage50 AS pc 
		WHERE	pc.[mapJobsID] = @intMapJobID
		/*
		AND		(
					(pc.ChangeFlag IS NULL) OR 
					(pc.ChangeFlag NOT IN ('I', 'U'))
				)
		*/
		AND		(
					pc.[ChangeFlag] IS NULL OR 
					pc.[ChangeFlag] = 'S'
				)
		AND		pc.[CampusPersonsID] IS NOT NULL
	END
ELSE
	BEGIN
		SELECT 	DISTINCT
				[PersonsID] = PC.[CampusPersonsID]
		FROM	Persons50 AS p 
				INNER JOIN AppPersonCoverage50 AS pc 
					ON 	pc.[mapJobsID] 	= 	p.[mapJobsID]
					AND	pc.[PersonsID] 	= 	p.[PersonsID]
					/*
					AND		(
								(pc.ChangeFlag IS NULL) OR 
								(pc.ChangeFlag NOT IN ('I', 'U'))
							)
					*/
					AND		(
								pc.[ChangeFlag] IS NULL OR 
								pc.[ChangeFlag] = 'S'
							)
					--		CampusPersonsID will be updated when Personrecord inserted onto Campus DB
					--		We should not have any record that CampusPersonsID is NULL
					AND		pc.[CampusPersonsID] IS NOT NULL
		WHERE	p.[mapJobsID] = @intMapJobID
		AND		UPPER(ISNULL(p.[ChangeFlag], '')) 	!= 	'E'
	END
	

RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

