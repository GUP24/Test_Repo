if exists (select * from sysobjects where id = object_id(N'[dbo].[PLIC_stp_CompanyPaid_InsertCvgAmt_Money]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[PLIC_stp_CompanyPaid_InsertCvgAmt_Money]
GO

CREATE PROCEDURE dbo.PLIC_stp_CompanyPaid_InsertCvgAmt_Money
    

/******************************************************************
Purpose :   

Inputs  :   None
		
Returns :   None


-- exec PLIC_stp_CompanyPaid_InsertCvgAmt_Money

MODIFICATION
-- PLIC
-- Company Paid Insert Coverage Amount script
-- Hung Bui		Created
-- Hung Bui		Modified	12/17/2001
--				Change rounding logic per Kevin in TTWEB #988
--
-- Note:
--		When move to production, only update elections where the volume is null
--

select	pc.volume, 
	ps.Salary3Value,
		case 
			when (ps.Salary3Value > 0) and (ps.Salary3Value < 50000) then 
				case 
					when cast(substring(right(cast(ps.Salary3Value as varchar), 6), 1, 3) as int) > 0 and 
						cast(substring(right(cast(ps.Salary3Value as varchar), 6), 1, 3) as int) < 500 then round(ps.Salary3Value + 500, -3)
					when cast(substring(right(cast(ps.Salary3Value as varchar), 6), 1, 3) as int) >= 500 then round(ps.Salary3Value, -3)
					else ps.Salary3Value
				end
			when (ps.Salary3Value >= 50000) then 50000
			else 0
		end

from	personcoverage as pc
		inner join persons as p on p.personsid = pc.personsid
                inner join PersonSalaryValue ps on p.PersonsID = ps.PersonsID
		inner join employers as e on e.employersid = pc.employersid
		inner join products as prd on prd.employersid = pc.employersid
			and prd.productsid = pc.productsid
		inner join options as o on o.employersid = pc.employersid
			and o.productsid = pc.productsid
			and o.optionsid = pc.optionsid

where	e.employerkey = '49'		-- PLIC

and	prd.employerkey = '13'		-- Group Life Product
and	o.employerkey = '10'		-- Company Paid Option
and	(pc.volume is null or pc.Volume = 0)
and	ps.Salary3Value is not null


    09032002    kbeke    Should actually update elections where volume is null or volume is 0 -- Campus
                will calculate the volume to be 0. 
                         Updated for v4.5
                         Wrapped in cursor so updates are one by one 
                         Update App table also

    10162002    kbeke    Need to be takign care of NextYear for AE !
                         Changed use of Salary2Value -> Salary3Value  (should make this dynamic ... )

******************************************************************/

AS
declare @PCID int


declare v cursor for 
    select pc.PersonsCoverageID 
    from PersonCoverage pc inner join persons as p on p.personsid = pc.personsid
                inner join PersonSalaryValue ps on p.PersonsID = ps.PersonsID
		inner join employers as e on e.employersid = pc.employersid
		inner join products as prd on prd.employersid = pc.employersid
			and prd.productsid = pc.productsid
		inner join options as o on o.employersid = pc.employersid
			and o.productsid = pc.productsid
			and o.optionsid = pc.optionsid
    where e.employerkey = '49'		-- PLIC

    and	prd.employerkey = '13'		-- Group Life Product
    and	o.employerkey = '10'		-- Company Paid Option
    and	(pc.volume is null or pc.Volume = 0)
    and	ps.Salary3Value is not null


open v 
fetch next from v into @PCID

while @@fetch_status = 0
    begin

        update	pc
        set	volume = 
		    case 
			when (ps.Salary3Value > 0) and (ps.Salary3Value < 50000) then 
				case 
					when cast(substring(right(cast(ps.Salary3Value as varchar), 6), 1, 3) as int) > 0 and 
						cast(substring(right(cast(ps.Salary3Value as varchar), 6), 1, 3) as int) < 500 then round(ps.Salary3Value + 500, -3)
					when cast(substring(right(cast(ps.Salary3Value as varchar), 6), 1, 3) as int) >= 500 then round(ps.Salary3Value, -3)
					else ps.Salary3Value
				end
			when (ps.Salary3Value >= 50000) then 50000
			else 0
		    end, 
                CoverageCostChangeDate = getdate(), 
                AuditLogonID = -27
        from	personcoverage as pc
		inner join persons as p on p.personsid = pc.personsid
                inner join PersonSalaryValue ps on p.PersonsID = ps.PersonsID
        where	pc.PersonsCoverageID = @PCID
            and	ps.Salary3Value is not null


        fetch next from v into @PCID
    end
close v
deallocate v





declare a cursor for 
    select pc.PersonsCoverageID 
    from AppPersonCoverage pc inner join persons as p on p.personsid = pc.personsid
                inner join PersonSalaryValue ps on p.PersonsID = ps.PersonsID
		inner join employers as e on e.employersid = pc.employersid
		inner join products as prd on prd.employersid = pc.employersid
			and prd.productsid = pc.productsid
		inner join options as o on o.employersid = pc.employersid
			and o.productsid = pc.productsid
			and o.optionsid = pc.optionsid
    where e.employerkey = '49'		-- PLIC

    and	prd.employerkey = '13'		-- Group Life Product
    and	o.employerkey = '10'		-- Company Paid Option
    and	(pc.volume is null or pc.Volume = 0)
    and	ps.Salary3Value is not null


open a 
fetch next from a into @PCID

while @@fetch_status = 0
    begin

        update	pc
        set	volume = 
		    case 
			when (ps.Salary3Value > 0) and (ps.Salary3Value < 50000) then 
				case 
					when cast(substring(right(cast(ps.Salary3Value as varchar), 6), 1, 3) as int) > 0 and 
						cast(substring(right(cast(ps.Salary3Value as varchar), 6), 1, 3) as int) < 500 then round(ps.Salary3Value + 500, -3)
					when cast(substring(right(cast(ps.Salary3Value as varchar), 6), 1, 3) as int) >= 500 then round(ps.Salary3Value, -3)
					else ps.Salary3Value
				end
			when (ps.Salary3Value >= 50000) then 50000
			else 0
		    end, 
                CoverageCostChangeDate = getdate(), 
                AuditLogonID = -27
        from	AppPersonCoverage as pc
		inner join persons as p on p.personsid = pc.personsid
                inner join PersonSalaryValue ps on p.PersonsID = ps.PersonsID
        where	pc.PersonsCoverageID = @PCID
            and	ps.Salary3Value is not null


        fetch next from a into @PCID
    end
close a
deallocate a







declare n cursor for 
    select pc.PersonsCoverageID 
    from NextYearPersonCoverage pc inner join persons as p on p.personsid = pc.personsid
                inner join NextYearSalaries ps on p.PersonsID = ps.PersonsID
		inner join employers as e on e.employersid = pc.employersid
		inner join NextYearProducts as prd on prd.employersid = pc.employersid
			and prd.productsid = pc.productsid
		inner join NextYearOptions as o on o.employersid = pc.employersid
			and o.productsid = pc.productsid
			and o.optionsid = pc.optionsid
    where e.employerkey = '49'		-- PLIC

    and	prd.employerkey = '13'		-- Group Life Product
    and	o.employerkey = '10'		-- Company Paid Option
    and	(pc.volume is null or pc.Volume = 0)
    and	ps.Salary3Value is not null


open n 
fetch next from n into @PCID

while @@fetch_status = 0
    begin

        update	pc
        set	volume = 
		    case 
			when (ps.Salary3Value > 0) and (ps.Salary3Value < 50000) then 
				case 
					when cast(substring(right(cast(ps.Salary3Value as varchar), 6), 1, 3) as int) > 0 and 
						cast(substring(right(cast(ps.Salary3Value as varchar), 6), 1, 3) as int) < 500 then round(ps.Salary3Value + 500, -3)
					when cast(substring(right(cast(ps.Salary3Value as varchar), 6), 1, 3) as int) >= 500 then round(ps.Salary3Value, -3)
					else ps.Salary3Value
				end
			when (ps.Salary3Value >= 50000) then 50000
			else 0
		    end, 
                CoverageCostChangeDate = getdate(), 
                AuditLogonID = -27
        from	NextYearPersonCoverage as pc
		inner join persons as p on p.personsid = pc.personsid
                inner join NextYearSalaries ps on p.PersonsID = ps.PersonsID
        where	pc.PersonsCoverageID = @PCID
            and	ps.Salary3Value is not null


        fetch next from n into @PCID
    end
close n
deallocate n